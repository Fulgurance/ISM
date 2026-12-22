module ISM
    class Software
        private class RetryableDownloadError < Exception

            getter retryAfter : Time::Span

            # Carries the reason for retrying and any short delay requested by the server.
            # Example: an HTTP 429 may request a two-second wait.
            def initialize(message : String, @retryAfter = 0.seconds, cause : Exception? = nil)
                super(message, cause: cause)
            end

        end
    end
end
