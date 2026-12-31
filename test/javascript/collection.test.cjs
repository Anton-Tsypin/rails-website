const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const vm = require("node:vm")

const source = fs.readFileSync(path.join(__dirname, "../../app/assets/javascripts/collection.js"), "utf8")

function collection(localStorage) {
  const buttons = ["1", "2"].map(save => ({
    dataset: { save },
    setAttribute(name, value) { this[name] = value }
  }))
  const warning = { hidden: true }
  const document = {
    querySelectorAll: () => buttons,
    querySelector: selector => selector === "#save-warning" ? warning : null,
    addEventListener() {}
  }
  const handlers = {}
  const window = { addEventListener(name, fn) { handlers[name] = fn } }
  vm.runInNewContext(source, { document, window, localStorage })
  return { buttons, warning, handlers }
}

test("a full storage area keeps changes in memory until a successful write", () => {
  let data = '["1"]'
  const storage = {
    getItem: () => data,
    setItem() { throw Error("quota") }
  }
  const { buttons, warning } = collection(storage)
  buttons[1].onclick()
  assert.equal(warning.hidden, false)
  assert.equal(buttons[1]["aria-pressed"], true)
  storage.setItem = (_, value) => { data = value }
  buttons[0].onclick()
  assert.equal(warning.hidden, true)
  assert.deepEqual(JSON.parse(data), ["2"])
})

test("changes from another tab are merged before saving and clearing is reflected", () => {
  let data = "invalid"
  const { buttons, handlers } = collection({
    getItem: () => data,
    setItem: (_, value) => { data = value }
  })
  assert.equal(buttons[0]["aria-pressed"], false)
  data = '["2"]'
  buttons[0].onclick()
  assert.deepEqual(JSON.parse(data), ["2", "1"])
  data = null
  handlers.storage({ key: null })
  assert.ok(buttons.every(button => !button["aria-pressed"]))
})
