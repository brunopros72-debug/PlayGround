(() => {
  const $ = (id) => document.getElementById(id);
  const game = $('game');
  const scene = $('scene');
  const dialogue = $('dialogue');
  const textEl = $('dialogueText');
  const speakerEl = $('speaker');
  const choicesEl = $('choices');
  const continueBtn = $('continueBtn');
  const startScreen = $('startScreen');
  const modalBackdrop = $('modalBackdrop');
  const modalTitle = $('modalTitle');
  const modalContent = $('modalContent');
  const toastEl = $('toast');
  const nodes = {
    opening: {speaker:'NARRACIÓN', text:'La niebla se tragó el sendero mucho antes de que Mitsu oyera el río. Sus gafas, siempre empañadas, apenas separaban los árboles de la noche.', next:'walk'},
    walk: {speaker:'MITSU', text:'Solo tengo que seguir las piedras blancas. Una más… y estaré en casa antes de que mamá se dé cuenta.', next:'glimmer'},
    glimmer: {speaker:'NARRACIÓN', text:'Entonces, algo brilló entre las raíces. No era una luciérnaga. La luz latía, lenta y paciente, como un corazón que llevara siglos esperando.', next:'find'},
    find: {speaker:'MITSU', text:'¿Una piedra? Parece… una estrella atrapada en el hielo.', next:'touchChoice'},
    touchChoice: {speaker:'NARRACIÓN', text:'El bosque guarda silencio. ¿Qué hará Mitsu?', choices:[
      {text:'Tomarla. La luz parece llamarla por su nombre.', next:'touch', flag:'curious'},
      {text:'Dejarla donde está y seguir el sendero.', next:'leave', flag:'careful'}
    ]},
    touch: {speaker:'NARRACIÓN', text:'Al rozarla, el mundo se quebró en un millón de destellos. Mitsu vio el río, la luna, sus propias manos… nítidos por primera vez. Y vio algo más: cada instante, suspendido a su alrededor.', next:'awaken'},
    leave: {speaker:'NARRACIÓN', text:'Mitsu dio un paso atrás. La piedra se elevó por sí sola y flotó hasta su palma. Un calor suave le recorrió el cuerpo; la niebla se volvió transparente y el bosque reveló todos sus secretos.', next:'awaken'},
    awaken: {speaker:'MITSU', text:'Puedo ver… ¡Puedo ver! Pero… si alguien lo descubre, todo cambiará. ¿Y si esto también puede desaparecer?', next:'power'},
    power: {speaker:'NARRACIÓN', text:'El tiempo obedeció a su miedo. Una gota de lluvia quedó quieta en el aire. Mitsu pensó en el instante anterior y el mundo retrocedió un latido.', next:'secret'},
    secret: {speaker:'MITSU', text:'Nadie tiene que saberlo. Puedo seguir usando el bastón, como siempre. Si creen que no veo, nadie hará preguntas.', next:'meeting'},
    meeting: {speaker:'NARRACIÓN', text:'Una voz surgió tras los árboles. Era Leo, su amigo de la infancia, con una linterna temblorosa y barro hasta las rodillas.', next:'leo'},
    leo: {speaker:'LEO', text:'¡Mitsu! Te estaba buscando. ¿Estás bien? Oí un ruido… y tu bastón está al otro lado del camino.', next:'honesty'},
    honesty: {speaker:'MITSU', text:'El corazón le golpeó el pecho. Podía fingir, contarle la verdad o probar el poder que acababa de despertar.', next:'tellChoice'},
    tellChoice: {speaker:'NARRACIÓN', text:'¿Qué le dirá a Leo?', choices:[
      {text:'Confiar en él: contarle lo que acaba de ocurrir.', next:'confess', flag:'trust'},
      {text:'Disimular: fingir que no ha visto nada.', next:'pretend', flag:'secret'},
      {text:'Detener el tiempo y escapar antes de responder.', next:'escape', flag:'bold'}
    ]},
    confess: {speaker:'MITSU', text:'Leo… puedo verte. La piedra me devolvió la vista. Y creo que puedo detener el tiempo.', next:'reaction'},
    pretend: {speaker:'MITSU', text:'Estoy bien. Solo… me tropecé. ¿Me ayudas a encontrar mi bastón?', next:'reaction'},
    escape: {speaker:'NARRACIÓN', text:'El mundo quedó inmóvil. Mitsu cruzó el claro sin hacer ruido. Pero al volver a soltar el tiempo, Leo seguía allí, mirándola con preocupación.', next:'reaction'},
    reaction: {speaker:'LEO', text:'Sea lo que sea, no tienes que resolverlo sola. Confiar en alguien también puede ser una forma de valentía.', next:'river'},
    river: {speaker:'NARRACIÓN', text:'Un estruendo sacudió el bosque: la crecida había roto el viejo puente. Al otro lado, una niña pedía ayuda desde una roca rodeada por el río.', next:'bridge'},
    bridge: {speaker:'MITSU', text:'Puedo parar el agua… o volver atrás y buscar otro camino. Pero cada vez que lo hago, siento que la piedra se enfría.', next:'bridgeChoice'},
    bridgeChoice: {speaker:'NARRACIÓN', text:'La corriente crece. Elige cómo usar el don.', choices:[
      {text:'Detener el tiempo y cruzar por las piedras quietas.', next:'save', flag:'brave'},
      {text:'Retroceder hasta antes de que cediera el puente.', next:'rewindPath', flag:'wise'},
      {text:'Pedir ayuda a Leo y confiar en que juntos podrán cruzar.', next:'together', flag:'trust'}
    ]},
    save: {speaker:'NARRACIÓN', text:'Mitsu alzó la mano. La lluvia se volvió cristal, el río dejó de rugir. Avanzó sobre el cauce inmóvil y llevó a la niña hasta la orilla. La piedra ardió con luz dorada.', next:'endingHero'},
    rewindPath: {speaker:'NARRACIÓN', text:'Mitsu cerró los ojos y giró la piedra. El puente se recompuso, el agua retrocedió y el tiempo regresó a un instante más amable. Esta vez, encontró una ruta segura entre los árboles.', next:'endingBalance'},
    together: {speaker:'LEO', text:'¡A la cuenta de tres! Yo te guío, tú sujetas la cuerda. No necesitamos magia para ser valientes.', next:'endingTogether'},
    endingHero: {speaker:'EPÍLOGO', text:'Desde aquella noche, Mitsu dejó de esconder la luz de sus ojos. El bosque la llamó guardiana del instante: una heroína capaz de hacer una pausa, cuando el mundo más la necesitaba.', ending:true, endingTitle:'La guardiana del instante', endingText:'Mitsu eligió usar su don para proteger a los demás. La piedra brilló con más fuerza que nunca.'},
    endingBalance: {speaker:'EPÍLOGO', text:'Mitsu aprendió que no todo error necesita borrarse. Algunos caminos se arreglan mirando hacia delante. La piedra quedó junto a su corazón, tranquila por primera vez en siglos.', ending:true, endingTitle:'Un mañana nuevo', endingText:'Mitsu encontró el equilibrio: no cambiar cada instante, sino elegir qué hacer con él.'},
    endingTogether: {speaker:'EPÍLOGO', text:'Con Leo a su lado, Mitsu llegó hasta la niña. No detuvo el tiempo ni cambió el pasado. Por primera vez, dejó que alguien la guiara, y descubrió que la confianza también abre los ojos.', ending:true, endingTitle:'A través de la niebla', endingText:'Mitsu compartió su secreto y entendió que la magia más poderosa era no tener que estar sola.'}
  };
  let current = 'opening';
  let history = [];
  let paused = false;
  let started = false;
  let auto = false;
  let autoTimer = null;
  let toastTimer = null;
  let linesSeen = 1;
  const flags = {};

  function showToast(message) {
    toastEl.textContent = message;
    toastEl.classList.add('visible');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => toastEl.classList.remove('visible'), 2300);
  }
  function updateProgress() {
    const pct = Math.min(100, Math.round((Object.keys(nodes).indexOf(current) + 1) / Object.keys(nodes).length * 100));
    $('progress').style.width = `${pct}%`;
    $('lineCounter').textContent = `${String(linesSeen).padStart(2,'0')} / 12`;
  }
  function render(id, saveHistory = false) {
    if (!nodes[id]) return;
    if (saveHistory && current) history.push({current, flags:{...flags}, linesSeen});
    current = id;
    const node = nodes[id];
    speakerEl.textContent = node.speaker;
    textEl.textContent = node.text;
    choicesEl.innerHTML = '';
    dialogue.classList.toggle('has-choices', !!node.choices);
    dialogue.classList.toggle('ending', !!node.ending);
    continueBtn.querySelector('span:first-child').textContent = node.ending ? 'VOLVER A VIVIR' : 'CONTINUAR';
    if (node.choices) {
      node.choices.forEach((choice, index) => {
        const button = document.createElement('button');
        button.className = 'choice';
        button.innerHTML = `<span>0${index + 1}</span><span>${choice.text}</span>`;
        button.addEventListener('click', () => choose(choice));
        choicesEl.appendChild(button);
      });
    }
    if (node.ending) {
      $('location').textContent = node.endingTitle.toUpperCase();
      showToast(node.endingTitle);
    } else if (['river','bridge','bridgeChoice','save','rewindPath','together'].includes(id)) {
      $('location').textContent = 'EL PUENTE DEL RÍO';
    } else {
      $('location').textContent = 'BOSQUE DE LAS HORAS';
    }
    $('chapter').textContent = node.ending ? 'EPÍLOGO' : (['river','bridge','bridgeChoice','save','rewindPath','together'].includes(id) ? 'CAPÍTULO II' : 'CAPÍTULO I');
    if (['touch','leave','awaken'].includes(id)) {
      game.classList.add('chapter-glow');
      setTimeout(() => game.classList.remove('chapter-glow'), 850);
    }
    if (id === 'save' || id === 'rewindPath' || id === 'together') {
      $('weather').textContent = 'NOCHE · 21:18';
      $('relic').style.opacity = '.42';
    }
    if (node.ending) $('relic').style.opacity = '.8';
    linesSeen++;
    updateProgress();
    if (auto) planAuto();
  }
  function choose(choice) {
    if (choice.flag) flags[choice.flag] = (flags[choice.flag] || 0) + 1;
    render(choice.next, true);
  }
  function advance() {
    if (!started || paused) return;
    const node = nodes[current];
    if (node.choices) return;
    if (node.ending) { restart(); return; }
    if (node.next) render(node.next, true);
  }
  function planAuto() {
    clearTimeout(autoTimer);
    if (!auto || nodes[current].choices || nodes[current].ending) return;
    autoTimer = setTimeout(advance, Math.max(3000, nodes[current].text.length * 45));
  }
  function togglePause() {
    if (!started) { showToast('El tiempo aún no ha comenzado.'); return; }
    paused = !paused;
    game.classList.toggle('paused', paused);
    $('freezeOverlay').classList.toggle('active', paused);
    $('pauseBtn').classList.toggle('active', paused);
    $('pauseBtn').querySelector('b').textContent = paused ? 'Reanudar' : 'Detener';
    if (paused) clearTimeout(autoTimer); else planAuto();
    showToast(paused ? 'El tiempo se ha detenido.' : 'El tiempo vuelve a fluir.');
  }
  function rewind() {
    if (!started) { showToast('Primero, comienza la historia.'); return; }
    if (!history.length) { showToast('No hay ningún instante anterior.'); return; }
    const previous = history.pop();
    Object.keys(flags).forEach(key => delete flags[key]);
    Object.assign(flags, previous.flags);
    linesSeen = previous.linesSeen;
    paused = false;
    game.classList.remove('paused');
    $('freezeOverlay').classList.remove('active');
    $('pauseBtn').classList.remove('active');
    $('pauseBtn').querySelector('b').textContent = 'Detener';
    game.classList.add('rewinding');
    $('flash').classList.remove('active');
    void $('flash').offsetWidth;
    $('flash').classList.add('active');
    render(previous.current);
    showToast('Un instante atrás… puedes elegir de nuevo.');
    setTimeout(() => game.classList.remove('rewinding'), 650);
  }
  function restart() {
    history = [];
    Object.keys(flags).forEach(key => delete flags[key]);
    linesSeen = 0;
    paused = false;
    game.classList.remove('paused');
    $('freezeOverlay').classList.remove('active');
    $('pauseBtn').classList.remove('active');
    $('pauseBtn').querySelector('b').textContent = 'Detener';
    $('relic').style.opacity = '.8';
    $('weather').textContent = 'NOCHE · 21:17';
    render('opening');
    showToast('La historia comienza de nuevo.');
  }
  function openModal(kind) {
    clearTimeout(autoTimer);
    if (kind === 'journal') {
      modalTitle.textContent = 'Diario de Mitsu';
      modalContent.innerHTML = '<p><em>21:17 — Bosque de las Horas</em></p><p>Las gafas ya no se empañan. Veo cada hoja, cada estrella… y el instante antes de que suceda. La piedra me dio algo imposible. ¿Podré seguir siendo yo?</p><ul><li>Una piedra que brilla entre las raíces.</li><li>Un secreto que pesa más que el bastón.</li><li>Un amigo que no ha dejado de buscarme.</li></ul><p><small>Lo que elijas puede cambiar el final.</small></p>';
    } else {
      modalTitle.textContent = 'Ajustes';
      modalContent.innerHTML = '<p>Una historia interactiva sobre una chica con baja visión que descubre una piedra capaz de revelar el mundo y alterar el tiempo.</p><p><b>Controles</b><br>Espacio / Enter — continuar<br>Q — detener o reanudar el tiempo<br>R — retroceder un momento<br>Esc — cerrar esta ventana</p><p>Usa el botón <b>Retroceder</b> para deshacer una elección y explorar otro camino.</p>';
    }
    modalBackdrop.hidden = false;
  }
  $('startBtn').addEventListener('click', () => {
    started = true;
    game.classList.add('started');
    startScreen.classList.add('hidden');
    render('opening');
  });
  continueBtn.addEventListener('click', advance);
  $('pauseBtn').addEventListener('click', togglePause);
  $('rewindBtn').addEventListener('click', rewind);
  $('restartBtn').addEventListener('click', restart);
  $('journalBtn').addEventListener('click', () => openModal('journal'));
  $('settingsBtn').addEventListener('click', () => openModal('settings'));
  $('modalClose').addEventListener('click', () => {modalBackdrop.hidden = true; if (auto) planAuto();});
  modalBackdrop.addEventListener('click', e => {if (e.target === modalBackdrop) {modalBackdrop.hidden = true; if (auto) planAuto();}});
  $('fullscreenBtn').addEventListener('click', () => {
    if (!document.fullscreenElement) document.documentElement.requestFullscreen?.(); else document.exitFullscreen?.();
  });
  $('autoBtn').addEventListener('click', () => {
    auto = !auto;
    $('autoBtn').textContent = auto ? '●' : '○';
    showToast(auto ? 'Avance automático activado.' : 'Avance automático desactivado.');
    if (auto) planAuto(); else clearTimeout(autoTimer);
  });
  document.addEventListener('keydown', e => {
    if (e.key === 'Escape') {modalBackdrop.hidden = true; return;}
    if (modalBackdrop.hidden === false) return;
    if (e.key.toLowerCase() === 'q') {togglePause(); return;}
    if (e.key.toLowerCase() === 'r') {rewind(); return;}
    if (e.key === ' ' || e.key === 'Enter') {e.preventDefault(); if (!started) $('startBtn').click(); else advance(); return;}
    if (['1','2','3'].includes(e.key) && nodes[current]?.choices) {
      const choice = nodes[current].choices[Number(e.key)-1]; if (choice) choose(choice);
    }
  });
  // Start on a fully rendered title screen without advancing the story underneath it.
  speakerEl.textContent = 'NARRACIÓN';
  textEl.textContent = 'La niebla se tragó el sendero mucho antes de que Mitsu oyera el río.';
  updateProgress();
})();
