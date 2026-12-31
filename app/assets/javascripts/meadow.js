(() => {
  const meadow = document.querySelector("#meadow")
  const header = meadow.parentElement
  const sprite = meadow.querySelector("img")
  const button = document.querySelector("#motion")
  const reduced = matchMedia("(prefers-reduced-motion: reduce)")
  let paused = reduced.matches
  let width, height, reach, obstacles, flock
  let releaseTimer, pointer = null, frame = 0, last = 0
  const clamp = (v, min, max) => Math.max(min, Math.min(max, v))

  function confine(b) {
    const pad = b.r + 4
    b.x = clamp(b.x, pad, width - pad)
    b.y = clamp(b.y, pad, height - pad)
    for (const box of obstacles) {
      const dx = b.x - clamp(b.x, box.left, box.right)
      const dy = b.y - clamp(b.y, box.top, box.bottom)
      const d = Math.hypot(dx, dy)
      if (d < pad && d > 0) {
        b.x += dx * (pad / d - 1)
        b.y += dy * (pad / d - 1)
      }
    }
  }

  function draw(b) {
    b.node.style.transform = 'translate3d(' + (b.x - b.size / 2) + 'px,' +
      (b.y - b.size / 2) + 'px,0) rotate(' + (b.tilt + b.vx * .018) +
      'deg) scaleX(' + b.face + ')'
  }

  function layout() {
    width = meadow.clientWidth
    height = meadow.clientHeight
    if (!width || !height) return
    const top = meadow.getBoundingClientRect().top
    obstacles = [header.querySelector(".identity"), button].map(el => {
      const box = el.getBoundingClientRect()
      return { left: box.left, right: box.right, top: box.top - top, bottom: box.bottom - top }
    })
    const base = Math.min(76, Math.sqrt(width * height) / 10)
    reach = base * 2.15
    const count = clamp(Math.round(width / 55) + 9, 23, 44)
    flock = []
    meadow.replaceChildren()
    // Spread home positions across the available space, largest first.
    let seed = 491
    const random = () => (seed = seed * 16807 % 2147483647) / 2147483647
    for (let i = 0; i < count; i++) {
      const size = Math.round(base * (1.12 - .53 * i / count))
      const r = size * .56
      let best = 0, home
      for (let n = 0; n < 120; n++) {
        const x = r + 6 + random() * (width - 2 * r - 12)
        const y = r + 6 + random() * (height - 2 * r - 12)
        let gap = Math.min(x, width-x, y, height-y) - r
        for (const box of obstacles) {
          gap = Math.min(gap, Math.hypot(x - clamp(x, box.left, box.right),
            y - clamp(y, box.top, box.bottom)) - r - 10)
        }
        for (const other of flock) {
          gap = Math.min(gap, (Math.hypot(other.x-x, other.y-y) - other.r - r) / 2)
        }
        if (gap > Math.max(best, 3)) {
          best = gap
          home = { x, y }
        }
      }
      if (!home) continue
      const node = sprite.cloneNode()
      node.hidden = false
      node.width = node.height = size
      const b = { ...home, home, node, size, r, vx: 0, vy: 0,
        tilt: random() * 28 - 14, face: home.x < width / 2 ? -1 : 1 }
      flock.push(b)
      draw(b)
      meadow.append(node)
    }
    wake()
  }

  function separate() {
    for (let i = 0; i < flock.length; i++) {
      const a = flock[i]
      for (let j = 0; j < i; j++) {
        const b = flock[j]
        const dy = a.y - b.y
        const dx = a.x - b.x || (dy === 0 ? .001 : 0)
        const min = a.r + b.r + 5
        const d2 = dx*dx + dy*dy
        if (d2 >= min*min) continue
        const push = (min / Math.sqrt(d2) - 1) / 2
        a.x += dx * push
        a.y += dy * push
        b.x -= dx * push
        b.y -= dy * push
      }
      confine(a)
    }
  }

  function step(dt) {
    for (const b of flock) {
      b.oldX = b.x
      b.oldY = b.y
      // Approach a desired velocity without a spring. Return more slowly than escape.
      let vx = (b.home.x - b.x) * 1.25
      let vy = (b.home.y - b.y) * 1.25
      if (pointer) {
        const dx = b.x - pointer.x, dy = b.y - pointer.y
        const d = Math.hypot(dx, dy)
        if (d < reach) {
          const t = 1 - d / reach
          const speed = reach * 2.4 * t * t * (3 - 2 * t)
          vx += speed * (d ? dx / d : -b.face)
          vy += speed * (d ? dy / d : .25)
          const pad = b.r + 4
          const blockX = clamp(1 - (Math.min(b.x, width-b.x) - pad) / b.r, 0, 1)
          const blockY = clamp(1 - (Math.min(b.y, height-b.y) - pad) / b.r, 0, 1)
          if ((b.x - width/2) * dx > 0) vy += speed * blockX * (pointer.y < height/2 ? .5 : -.5)
          if ((b.y - height/2) * dy > 0) vx += speed * blockY * (pointer.x < width/2 ? .5 : -.5)
        }
      }
      const blend = 1 - Math.exp(-dt * 16)
      b.x += (b.vx + (vx - b.vx) * blend) * dt
      b.y += (b.vy + (vy - b.vy) * blend) * dt
      confine(b)
    }
    // Project contacts several times so neighbours can give way at edges.
    for (let i = 0; i < 3; i++) separate()
    for (const b of flock) {
      b.vx = (b.x - b.oldX) / dt
      b.vy = (b.y - b.oldY) / dt
    }
  }

  function tick(now) {
    frame = 0
    const elapsed = last ? clamp((now - last) / 1000, .001, .05) : 1/60
    last = now
    const steps = Math.ceil(elapsed * 90)
    for (let i = 0; i < steps; i++) step(elapsed / steps)
    for (const b of flock) draw(b)
    if (flock.some(b => Math.abs(b.vx) + Math.abs(b.vy) > .35)) wake()
    else last = 0
  }

  function wake() {
    if (flock?.length && !frame && !paused && !document.hidden) frame = requestAnimationFrame(tick)
  }

  function reset() {
    clearTimeout(releaseTimer)
    pointer = null
    cancelAnimationFrame(frame)
    frame = last = 0
    wake()
  }

  function setPaused(value) {
    paused = value
    button.classList.toggle("paused", paused)
    button.title = paused ? "Включить анимацию" : "Приостановить анимацию"
    button.setAttribute("aria-label", button.title)
    reset()
  }

  function repel(event) {
    clearTimeout(releaseTimer)
    if (paused) return
    pointer = { x: event.clientX, y: event.clientY - header.getBoundingClientRect().top }
    wake()
  }

  button.hidden = false
  button.onclick = () => setPaused(!paused)
  reduced.onchange = () => setPaused(reduced.matches)
  header.addEventListener("pointermove", repel, { passive: true })
  header.addEventListener("pointerdown", repel, { passive: true })
  // Keep a short tap active long enough to be seen even between frames.
  window.addEventListener("pointerup", e => {
    if (e.pointerType !== "mouse") releaseTimer = setTimeout(reset, 240)
  })
  window.addEventListener("pointercancel", reset)
  header.addEventListener("pointerleave", e => {
    if (e.pointerType === "mouse") reset()
  })
  document.addEventListener("visibilitychange", reset)
  window.addEventListener("blur", reset)
  window.addEventListener("scroll", () => { if (pointer) reset() }, { passive: true })
  const observer = new ResizeObserver(layout)
  observer.observe(meadow)
  observer.observe(header.querySelector(".identity"))
  setPaused(paused)
})()
