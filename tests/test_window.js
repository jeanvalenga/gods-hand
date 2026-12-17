const {JSDOM} = require('jsdom');

module.exports = function testWindow(html) {
  const {window} = new JSDOM(html, {pretendToBeVisual: true, url: 'http://localhost/'});
  // O código do jogo roda no contexto global do Node. save_test usa seu próprio armazenamento.
  Object.defineProperty(globalThis, 'localStorage', {value: window.localStorage, configurable: true, writable: true});

  // O jsdom relata exceções de listeners na janela, sem lançá-las em dispatchEvent.
  window.addEventListener('error', event => {
    console.error(event.error || event.message);
    process.exit(1);
  });
  return window;
};
