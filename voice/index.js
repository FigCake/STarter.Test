// The part of window.Timbre that the widget uses, without any voice: it "reads" until someone stops it.
let state = {busy: false}, all = new Set();
const set = s => { state = s; for (const f of all) f({...s}); };
window.said_ = [];
window.Timbre = Object.freeze({
    state: () => ({...state}), isSpeaking: () => state.busy, onState: f => (all.add(f), () => all.delete(f)),
    read: async id => { const m = SillyTavern.getContext().chat[id]; window.said_.push(id); set({busy: true, speaker: m.name, text: m.mes, messageId: id, index: 0}); },
    stop: async () => { window.said_.push('stop'); set({busy: false}); },
});
window.dispatchEvent(new CustomEvent('timbre:ready'));
