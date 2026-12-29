(() => {
  const works = [...document.querySelectorAll("[data-genre]")]
  const filters = document.querySelectorAll("[data-filter]")
  const viewer = document.querySelector("dialog")
  const image = viewer.querySelector("img")
  let selection = works, current = 0

  for (const filter of filters) {
    filter.onclick = () => {
      for (const other of filters) other.setAttribute("aria-pressed", other === filter)
      const genre = filter.dataset.filter
      for (const work of works) work.hidden = !!genre && work.dataset.genre !== genre
      selection = works.filter(work => !work.hidden)
    }
  }

  function show(index) {
    current = (index + selection.length) % selection.length
    const work = selection[current]
    image.src = work.href
    image.alt = work.querySelector("img").alt
    viewer.querySelector("#caption").replaceChildren(work.querySelector("template").content.cloneNode(true))
    viewer.querySelector(".counter").textContent = (work.dataset.demo === 'true' ? 'Демо ИИ · цена условная · ' : '') + (current + 1) + ' из ' + selection.length
  }

  for (const work of works) {
    work.onclick = event => {
      if (event.ctrlKey || event.metaKey || event.shiftKey) return
      event.preventDefault()
      show(selection.indexOf(work))
      viewer.showModal()
    }
  }
  const [close, previous, next] = viewer.querySelectorAll("button")
  close.onclick = () => viewer.close()
  previous.onclick = () => show(current - 1)
  next.onclick = () => show(current + 1)
  viewer.onclick = e => { if (e.target === viewer) viewer.close() }
  viewer.onkeydown = e => {
    if (e.key === "ArrowLeft") previous.click()
    if (e.key === "ArrowRight") next.click()
  }
  let start
  image.ontouchstart = e => { start = e.touches.length === 1 ? e.touches[0] : null }
  image.ontouchend = e => {
    if (!start) return
    const dx = e.changedTouches[0].clientX - start.clientX
    const dy = e.changedTouches[0].clientY - start.clientY
    if (Math.abs(dx) > Math.max(45, Math.abs(dy))) show(current - Math.sign(dx))
    start = null
  }
})()
