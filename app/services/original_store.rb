require "aws-sdk-s3"

class OriginalStore
  class Unavailable < StandardError; end

  def self.call(action, key, file = nil)
    raise ArgumentError unless key.match?(/\A[0-9a-f]{32}\z/)
    unless Rails.env.production?
      path = Rails.root.join("storage", Rails.env, "originals", key)
      case action
      when :put
        FileUtils.mkdir_p(path.dirname)
        FileUtils.cp(file.path, path)
      when :get then return File.binread(path)
      when :delete then FileUtils.rm_f(path)
      end
      return
    end

    client = Aws::S3::Client.new(
      endpoint: ENV.fetch("GALLERY_S3_ENDPOINT"), region: ENV.fetch("GALLERY_S3_REGION"),
      credentials: Aws::Credentials.new(ENV.fetch("GALLERY_S3_ID"), ENV.fetch("GALLERY_S3_SECRET")),
      force_path_style: true, request_checksum_calculation: "when_required",
      http_open_timeout: 4, http_read_timeout: 12, retry_limit: 1
    )
    args = { bucket: "gallery-originals", key: key }
    case action
    when :put then File.open(file.path, "rb") { |io| client.put_object(**args, body: io, content_type: "application/octet-stream") }
    when :get then client.get_object(**args).body.read
    when :delete then client.delete_object(**args)
    end
  rescue Aws::Errors::ServiceError, Seahorse::Client::NetworkingError, KeyError, SystemCallError => e
    Rails.logger.error("Original storage #{action}: #{e.class}")
    raise Unavailable
  end
end
