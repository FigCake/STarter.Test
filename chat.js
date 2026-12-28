(async()=>{const c=SillyTavern.getContext(),w=t=>new Promise(r=>setTimeout(r,t)),o=c.chatCompletionSettings;
o.chat_completion_source='custom';o.custom_url='http://127.0.0.1:8000/v1';o.custom_model='test';o.stream_openai=true;
const s=document.querySelector('#chat_completion_source');s.value='custom';s.dispatchEvent(new Event('change',{bubbles:true}));
const u=document.querySelector('#custom_api_url_text');u.value=o.custom_url;u.dispatchEvent(new Event('input',{bubbles:true}));const m=document.querySelector('#custom_model_id');m.value='test';m.dispatchEvent(new Event('input',{bubbles:true}));
document.querySelector('#api_button_openai').click();await w(4000);const on=SillyTavern.getContext().onlineStatus;
await c.selectCharacterById(0);await w(3000);const t=document.querySelector('#send_textarea');t.value='hi';t.dispatchEvent(new Event('input',{bubbles:true}));document.querySelector('#send_but').click();return JSON.stringify({on,who:SillyTavern.getContext().name2});})()
