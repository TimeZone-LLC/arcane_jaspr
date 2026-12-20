const assert = require('node:assert/strict')

async function openPicker(trigger) {
  await trigger.click()
  const popup = trigger.page().locator('[data-select-popup][role=listbox]:visible')
  await popup.waitFor()
  assert.equal(await trigger.getAttribute('aria-expanded'), 'true')
  return popup
}

async function labels(trigger) {
  const popup = await openPicker(trigger)
  const choices = await popup.getByRole('option').evaluateAll(rows => rows.map(row => row.getAttribute('aria-label')))
  await trigger.page().keyboard.press('Escape')
  await popup.waitFor({state:'hidden'})
  return choices
}

async function choose(trigger, choice) {
  const popup = await openPicker(trigger)
  const option = typeof choice === 'string'
    ? popup.locator('[role=option][value="'+choice+'"]')
    : popup.getByRole('option', {name:choice.label, exact:true})
  await option.click()
  await popup.waitFor({state:'hidden'})
}

module.exports = {openPicker, labels, choose}
