class ProcessRequest
        Result = Struct.new(
            :request_id,
            :results,
            :status,
            :query_description,
            :errors,
            keyword_init: true
        )

        def self.call(...)
            new(...).call
        end

        def initialize(uploaded_file:, client_ip:)
            @uploaded = uploaded_file
            @client_ip = client_ip
            @started_at = Process.clock_gettime(Process::CLOCK_MONOTONIC)
        end

        def call
            validate!
            create_request!
            upload_blob!
            aggregate!
            persist_metadata!
            finalize!

            success_result
        rescue ImageUploadValidationService::ValidationError => e
            failure_result([ e.message ], :bad_request)
        rescue => e
            handle_failure(e)
            failure_result([ "Search request failed: #{e.message}" ], :bad_gateway)
        ensure
            @blob&.purge_later
        end

        private

        def validate!
            ImageUploadValidationService.call(uploaded_file: @uploaded)
        end

        def create_request!
            @request_record = ImageSearchRequest.create!(
            submitted_at: Time.current,
            client_ip: @client_ip,
            upload_filename: @uploaded.original_filename,
            upload_content_type: @uploaded.content_type,
            upload_size_bytes: @uploaded.size,
            status: :searching
            )
        end

        def upload_blob!
            @uploaded.tempfile.rewind

            @blob = ActiveStorage::Blob.create_and_upload!(
            io: @uploaded.tempfile,
            filename: @uploaded.original_filename,
            content_type: @uploaded.content_type
            )
        end

        def aggregate!
            @aggregation = MarketplaceAggregationService.call(
            image_blob: @blob,
            upload_filename: @uploaded.original_filename
            )

            @no_results = @aggregation[:items].empty?
        end

        def persist_metadata!
            ImageSearchMetadataService.call(
            request_record: @request_record,
            aggregation_result: @aggregation,
            no_results: @no_results
            )
        end

        def finalize!
            @request_record.update!(
            status: @no_results ? :no_results : :completed,
            processing_duration_ms: elapsed_ms
            )
        end

        def success_result
            Result.new(
            request_id: @request_record.id,
            results: formatted_results,
            status: @no_results ? "no_results" : "completed",
            query_description: @aggregation[:query_description],
            errors: build_errors,
            )
        end

        def failure_result(errors, status)
            Result.new(
            request_id: nil,
            results: [],
            status: nil,
            query_description: nil,
            errors: errors,
            http_status: status
            )
        end

        def handle_failure(error)
            @request_record&.update(
            status: :failed,
            error_code: error.class.name,
            error_message: error.message
            )
        end

        def formatted_results
            @request_record.product_candidates
            .order(rank_position: :asc)
            .map { |c| ProductCandidatePresenter.new(c).as_json }
        end

        def build_errors
            [].tap do |arr|
            arr << @aggregation[:error_message] if @aggregation[:error_message].present?
            end
        end

        def elapsed_ms
            ((Process.clock_gettime(Process::CLOCK_MONOTONIC) - @started_at) * 1000).round
        end
end
