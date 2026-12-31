require "open3"

class PaintingUpload
  class Invalid < StandardError; end
  class Unavailable < StandardError; end

  def initialize(file)
    @file = file
  end

  def process
    raise Invalid unless @file.is_a?(ActionDispatch::Http::UploadedFile) && @file.size.between?(1, 15.megabytes)
    header = File.binread(@file.path, 12)
    format = case header
    when /\A\xff\xd8\xff/n then "jpeg"
    when /\A\x89PNG\r\n\x1a\n/n then "png"
    when /\ARIFF....WEBP/mn then "webp"
    else raise Invalid
    end
    source = "#{format}:#{@file.path}[0]"
    limits = %w[-limit thread 1 -limit memory 96MiB -limit map 128MiB -limit disk 512MiB -limit time 20]
    info, _, ok = Open3.capture3("identify", *limits, "-ping", "-format", "%w %h", source)
    width, height = info.split.map(&:to_i)
    raise Invalid unless ok.success? && width && height && (width * height).between?(1, 40_000_000)

    Dir.mktmpdir do |dir|
      preview = File.join(dir, "preview.webp")
      thumb = File.join(dir, "thumbnail.webp")
      _, _, ok = Open3.capture3("convert", *limits, source, "-auto-orient", "-colorspace", "sRGB",
        "-strip", "-resize", "1800x1800>", "-quality", "88", "-write", preview,
        "-resize", "640x640>", "-quality", "82", thumb)
      raise Invalid unless ok.success?
      { preview: File.binread(preview), thumbnail: File.binread(thumb) }
    end
  rescue SystemCallError => e
    Rails.logger.error("Image processing unavailable: #{e.class}")
    raise Unavailable
  end
end
