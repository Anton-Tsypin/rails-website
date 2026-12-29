(() => {
  const dialog = document.querySelector("#interior")
  const open = document.querySelector("#try-room")
  const wall = dialog.querySelector(".wall")
  const art = wall.querySelector("img")
  const photo = dialog.querySelector("[type=file]")
  const calibration = dialog.querySelector("#calibrate")
  const width = calibration.querySelector("input")
  const status = dialog.querySelector("[role=status]")
  const rooms = dialog.querySelectorAll("[data-room]")
  const [w, h] = dialog.dataset.size.replaceAll(",", ".").split(" × ").map(Number)
  if (!(w > 0 && h > 0)) return

  // Approximate wall spans based on the sofa and bed in each photograph.
  const scenes = {
    living: { span: 350, ratio: 1122 / 728, bottom: 0.59 },
    bed: { span: 410, ratio: 1122 / 669, bottom: 0.56 }
  }
  let x, y, halfW, halfH, drag, url, pending
  function message(text) {
    status.textContent = text
    status.hidden = !text
  }

  function place(left, top) {
    const floor = scenes[wall.dataset.scene].bottom
    x = Math.min(1 - halfW, Math.max(halfW, left))
    y = Math.min(floor - halfH, Math.max(halfH, top))
    art.style.left = x * 100 + "%"
    art.style.top = y * 100 + "%"
  }

  function layout(center) {
    const scene = scenes[wall.dataset.scene]
    const span = scene.span || width.valueAsNumber
    if (!scene.span && (!width.value || !width.validity.valid)) {
      art.hidden = true
      return message("Укажите ширину от 10 до 5000 см.")
    }
    halfW = w / span / 2
    halfH = h * scene.ratio / span / 2
    art.hidden = halfW > 0.5 || halfH > scene.bottom / 2
    message(art.hidden ? "Картина не помещается на этой стене. Выберите другой интерьер или более широкий снимок." : "")
    art.style.width = halfW * 200 + "%"
    art.style.height = halfH * 200 + "%"
    if (center) place(0.5, scene.bottom * 0.52)
    else place(x, y)
  }

  function select(name) {
    const custom = name === "photo"
    wall.dataset.scene = name
    calibration.hidden = !custom
    wall.style.aspectRatio = custom ? String(scenes.photo.ratio) : ""
    wall.style.maxWidth = custom ? scenes.photo.ratio * 60 + "dvh" : ""
    wall.style.backgroundImage = 'url("' + (custom ? url : wall.dataset.background) + '")'
    for (const button of rooms) button.setAttribute("aria-pressed", button.dataset.room === name)
    layout(true)
  }

  open.hidden = false
  open.onclick = () => {
    select("living")
    dialog.showModal()
    dialog.scrollTop = 0
  }
  for (const button of rooms) {
    button.onclick = () => {
      if (button.dataset.room === "photo") photo.click()
      else select(button.dataset.room)
    }
  }
  dialog.querySelector("#reset-room").onclick = () => layout(true)
  dialog.querySelector("#frame").onchange = event => art.dataset.frame = event.target.value
  width.oninput = () => layout(false)

  photo.onchange = async () => {
    const file = photo.files[0]
    photo.value = ""
    if (!file) return
    const error = "Не удалось открыть фото. Выберите JPEG, PNG или WebP до 15 МБ."
    if (!["image/jpeg", "image/png", "image/webp"].includes(file.type) || file.size > 15 * 1024 ** 2) return message(error)
    const image = new Image()
    pending = image
    image.src = URL.createObjectURL(file)
    try {
      await image.decode()
      if (pending !== image) return
      if (url) URL.revokeObjectURL(url)
      url = image.src
      scenes.photo = { ratio: image.naturalWidth / image.naturalHeight, bottom: 1 }
      select("photo")
    } catch {
      if (pending === image) message(error)
    } finally {
      if (url !== image.src) URL.revokeObjectURL(image.src)
      if (pending === image) pending = null
    }
  }
  dialog.onclose = () => {
    pending = drag = null
    wall.style.backgroundImage = ""
    if (url) URL.revokeObjectURL(url)
    url = null
    open.focus()
  }

  art.onpointerdown = event => {
    if (event.button !== 0 || drag) return
    art.setPointerCapture(event.pointerId)
    drag = { id: event.pointerId, left: event.clientX, top: event.clientY, x, y, rect: wall.getBoundingClientRect() }
  }
  art.onpointermove = event => {
    if (drag?.id !== event.pointerId) return
    place(drag.x + (event.clientX - drag.left) / drag.rect.width, drag.y + (event.clientY - drag.top) / drag.rect.height)
  }
  art.onlostpointercapture = () => { drag = null }
  art.onkeydown = event => {
    const direction = { ArrowLeft: [-1, 0], ArrowRight: [1, 0], ArrowUp: [0, -1], ArrowDown: [0, 1] }[event.key]
    if (!direction) return
    event.preventDefault()
    place(x + direction[0] / 100, y + direction[1] / 100)
  }
})()
