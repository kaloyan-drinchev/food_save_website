// Rejected verifications, kept in this browser.
//
// The backend only knows "validated" / "notValidated", so a rejected business
// looks exactly like one that is still waiting. The admin's reason and the
// date are remembered here so the queue can tell them apart. Approving the
// business clears the record.
const KEY = 'fs_rejected_businesses'

function readAll() {
  try {
    return JSON.parse(localStorage.getItem(KEY) || '{}') || {}
  } catch {
    return {}
  }
}

function writeAll(all) {
  try {
    localStorage.setItem(KEY, JSON.stringify(all))
  } catch {
    // Storage unavailable (private window): the badge just falls back to Pending.
  }
}

export const rejections = {
  get: (businessId) => readAll()[String(businessId)] || null,
  set(businessId, reason) {
    const all = readAll()
    all[String(businessId)] = { reason, at: new Date().toISOString() }
    writeAll(all)
  },
  clear(businessId) {
    const all = readAll()
    delete all[String(businessId)]
    writeAll(all)
  },
}
