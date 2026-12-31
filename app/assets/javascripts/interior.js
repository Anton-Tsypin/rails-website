(() => {
  const dialog = document.querySelector("#interior")
  const open = document.querySelector("#try-room")
  const wall = dialog.querySelector(".wall")
  const plane = wall.querySelector(".wall-plane")
  const art = wall.querySelector("img")
  const photo = dialog.querySelector("[type=file]")
  const calibration = dialog.querySelector("#calibrate")
  const width = dialog.querySelector("#wall-width")
  const height = dialog.querySelector("#wall-height")
  const adjust = dialog.querySelector("#adjust-wall")
  const handles = [...wall.querySelectorAll(".corners button")]
  const angles = dialog.querySelectorAll("[data-angle]")
  const status = dialog.querySelector("[role=status]")
  const rooms = dialog.querySelectorAll("[data-room]")
  const [w, h] = dialog.dataset.size.replaceAll(",", ".").split(" × ").map(Number)
  if (!(w > 0 && h > 0)) return

  // Dimensions refer to the usable rectangle above the furniture, in cm.
  const front = bottom => [[0, 0], [1, 0], [1, bottom], [0, bottom]]
  const scenes = {
    living: { span: 350, rise: 350 * 728 / 1122 * 0.59, points: front(0.59) },
    bed: { span: 410, rise: 410 * 669 / 1122 * 0.56, points: front(0.56) },
    side: {
      span: 620, rise: 140, center: [0.31, 0.45],
      points: [[45, 20], [1340, 393], [1340, 610], [45, 645]].map(([x, y]) => [x / 1536, y / 1024])
    }
  }
  const clamp = (value, min, max) => Math.max(min, Math.min(max, value))
  let scene, projection, drag, url, pending
  let x, y, halfW, halfH

  function message(text) {
    status.textContent = text
    status.hidden = !text
  }

  function place(left, top) {
    x = clamp(left, halfW, 1 - halfW)
    y = clamp(top, halfH, 1 - halfH)
    art.style.left = x * 100 + "%"
    art.style.top = y * 100 + "%"
    scene.position = [x, y]
  }

  function project() {
    if (!dialog.open || !scene) return
    const rect = wall.getBoundingClientRect()
    const scale = Math.min(rect.width / scene.span, 2400 / scene.rise)
    const pw = scene.span * scale, ph = scene.rise * scale
    projection = new WallProjection(scene.points)
    plane.style.width = pw + "px"
    plane.style.height = ph + "px"
    plane.style.transform = projection.transform(rect.width, rect.height, pw, ph)
    if (scene !== scenes.photo) return
    handles.forEach((button, index) => {
      const [u, v] = scene.points[index]
      button.style.left = u * 100 + "%"
      button.style.top = v * 100 + "%"
    })
    for (const button of angles) button.setAttribute("aria-pressed", scene.angle === Number(button.dataset.angle))
  }

  function layout(center = false) {
    if (scene === scenes.photo) {
      const span = width.valueAsNumber
      const aspect = scene.angle === null ? new WallProjection(scene.points).aspect(scene.ratio) : scene.ratio
      height.placeholder = span ? "≈ " + Math.round(span / aspect) : ""
      if (!span || !width.validity.valid || !height.validity.valid) {
        art.hidden = true
        return message("Укажите размеры от 10 до 5000 см.")
      }
      scene.span = span
      scene.rise = height.valueAsNumber || span / aspect
      if (scene.angle) scene.points = WallProjection.angled(scene.angle, span / scene.rise, scene.ratio)
    }
    project()
    halfW = w / scene.span / 2
    halfH = h / scene.rise / 2
    art.hidden = halfW > 0.5 || halfH > 0.5
    message(art.hidden ? "Картина не помещается на выбранном участке стены. Выберите участок побольше." : "")
    if (art.hidden) return
    art.style.width = halfW * 200 + "%"
    art.style.height = halfH * 200 + "%"
    const start = scene.center || [0.5, 0.5]
    place(...(center ? start : scene.position || start))
  }

  function edit(enabled) {
    wall.querySelector(".corners").hidden = !enabled
    wall.querySelector(".wall-grid").hidden = !enabled
    dialog.querySelector("#wall-editor").hidden = !enabled
    adjust.setAttribute("aria-expanded", enabled)
    adjust.textContent = enabled ? "Готово" : "Настроить стену"
    if (scene === scenes.photo) scene.editing = enabled
    wall.style.maxWidth = scene === scenes.photo ? scene.ratio * (enabled ? 48 : 62) + "dvh" : ""
  }

  function select(name) {
    const custom = name === "photo"
    scene = scenes[name]
    drag = pending = null
    wall.dataset.scene = name
    calibration.hidden = !custom
    wall.style.aspectRatio = custom ? String(scene.ratio) : ""
    const background = custom ? url : name === "side" ? wall.dataset.side : wall.dataset.background
    wall.style.backgroundImage = 'url("' + background + '")'
    for (const button of rooms) button.setAttribute("aria-pressed", button.dataset.room === name)
    edit(custom && scene.editing)
    layout()
  }

  open.hidden = false
  open.onclick = () => {
    dialog.showModal()
    select("living")
    dialog.scrollTop = 0
  }
  for (const button of rooms) {
    button.onclick = () => {
      if (button.dataset.room === "photo" && !url) photo.click()
      else select(button.dataset.room)
    }
  }
  dialog.querySelector("#replace-photo").onclick = () => photo.click()
  dialog.querySelector("#reset-room").onclick = () => layout(true)
  dialog.querySelector("#frame").onchange = event => art.dataset.frame = event.target.value
  adjust.onclick = () => {
    if (scene.editing && art.hidden) {
      status.scrollIntoView({ block: "nearest" })
      return
    }
    edit(!scene.editing)
  }
  for (const button of angles) {
    button.onclick = () => {
      scene.angle = Number(button.dataset.angle)
      if (!scene.angle) scene.points = front(1)
      layout()
    }
  }
  width.oninput = height.oninput = () => layout()
  new ResizeObserver(project).observe(wall)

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
      width.value = "350"
      height.value = ""
      scenes.photo = {
        ratio: image.naturalWidth / image.naturalHeight, points: front(1), angle: 0, editing: true
      }
      select("photo")
      dialog.scrollTop = 0
    } catch {
      if (pending === image) message(error)
    } finally {
      if (url !== image.src) URL.revokeObjectURL(image.src)
      if (pending === image) pending = null
    }
  }
  dialog.onclose = () => {
    pending = drag = scene = null
    wall.style.backgroundImage = ""
    if (url) URL.revokeObjectURL(url)
    url = null
    delete scenes.photo
    for (const preset of Object.values(scenes)) delete preset.position
    open.focus()
  }

  function moveCorner(index, u, v) {
    const points = scene.points.slice()
    points[index] = [clamp(u, 0, 1), clamp(v, 0, 1)]
    if (!WallProjection.valid(points)) return
    scene.points = points
    scene.angle = null
    if (!height.value && width.value && width.validity.valid) layout()
    else project()
  }

  function pointer(event) {
    const rect = wall.getBoundingClientRect()
    const u = (event.clientX - rect.left) / rect.width
    const v = (event.clientY - rect.top) / rect.height
    return event.currentTarget === art ? projection.unproject(u, v) : [u, v]
  }

  // Corner motion is in photo space. Painting motion is in wall space.
  for (const target of [art, ...handles]) {
    const index = handles.indexOf(target)
    const position = () => target === art ? [x, y] : scene.points[index]
    const move = (u, v) => target === art ? place(u, v) : moveCorner(index, u, v)
    target.onpointerdown = event => {
      if (event.button !== 0 || drag) return
      const start = pointer(event)
      if (!start) return
      const [left, top] = position()
      target.setPointerCapture(event.pointerId)
      drag = { id: event.pointerId, dx: left - start[0], dy: top - start[1] }
    }
    target.onpointermove = event => {
      if (drag?.id !== event.pointerId) return
      const point = pointer(event)
      if (point) move(point[0] + drag.dx, point[1] + drag.dy)
    }
    target.onlostpointercapture = () => { drag = null }
    target.onkeydown = event => {
      const direction = { ArrowLeft: [-1, 0], ArrowRight: [1, 0], ArrowUp: [0, -1], ArrowDown: [0, 1] }[event.key]
      if (!direction) return
      event.preventDefault()
      const [left, top] = position()
      const step = event.shiftKey ? 0.002 : 0.01
      move(left + direction[0] * step, top + direction[1] * step)
    }
  }
})()
