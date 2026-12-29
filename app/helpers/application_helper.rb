module ApplicationHelper
  def preview_path(work)
    work.demo? ? image_path(work.demo_file) : art_path(work, "preview", v: work.lock_version)
  end

  def inquiry(work)
    return "Здравствуйте! Хочу обсудить заказ картины." unless work
    question = work.listed? ? "Меня интересует картина" : "Хочу обсудить заказ работы в духе картины"
    "Здравствуйте! #{question} «#{work.name}». #{artwork_url(work)}"
  end
end
