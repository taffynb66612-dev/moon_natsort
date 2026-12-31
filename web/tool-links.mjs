// A separately downloaded HTML file links to the public tools. The ZIP
// sets data-suite on <html> so even file:// navigation stays inside it.
export function toolLink(file, english, protocol = location.protocol,
  suite = document.documentElement.hasAttribute('data-suite')) {
  const local = protocol === 'file:'
  const home = local && !suite ? 'https://taffynb66612-dev.github.io/moon_natsort/' : './'
  const path = file || (local && suite ? 'index.html' : '')
  return home + path + (english ? '?lang=en' : '')
}

function showToolkitLink(english) {
  if (location.protocol === 'file:') return
  let link = document.querySelector('footer [data-download-suite]')
  if (!link) {
    link = document.createElement('a')
    link.dataset.downloadSuite = ''
    link.href = './moon_natsort-offline.zip'
    link.download = 'moon_natsort-offline.zip'
    document.querySelector('footer').append(link)
  }
  link.textContent = english ? 'All four tools · ZIP ↓' : '四合一离线包 · ZIP ↓'
}
