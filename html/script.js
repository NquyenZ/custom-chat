let chatInput = document.getElementById('chat-input');
let chatMessages = document.getElementById('chat-messages');
let chatSuggestions = document.getElementById('chat-suggestions');
let chatBubbles = document.getElementById("chat-bubbles");
let charCounter = document.getElementById("char-counter");

let commandHistory = [];
let historyIndex = 0;
let maxCharacters = 250;
const bubbleElements = {};

function addMessageToChat(msg)
{
    let div = document.createElement('div');

    div.classList.add('chat-message');
    div.innerHTML = msg.replace(/{([0-9A-Fa-f]{6})}/g, (_, color) => `<span style="color:#${color}">`) + "</span>";

    chatMessages.appendChild(div);
    chatMessages.scrollTop = chatMessages.scrollHeight;
}

function scrollToBottom()
{
    chatMessages.scrollTop = chatMessages.scrollHeight;
}

function openChat()
{
    chatMessages.classList.add("active");

    chatInput.style.display = "block";
    chatInput.focus();
}

function closeChat()
{
    chatMessages.classList.remove("active");
    
    chatInput.style.display = "none";
    chatInput.value = "";

    scrollToBottom()
}

function formatBubbleMessage(text)
{
    return text
        .replace(/{([0-9A-Fa-f]{6})}/g, (_, color) => `<span style="color:#${color}">`)
        .replace(/{end}/g, "</span>");
}

function setBubbleColor(bubble, color)
{
    if(color)
    {
        const a = (typeof color.a === 'number') ? (color.a / 255) : 1;

        bubble.style.color = `rgba(${color.r}, ${color.g}, ${color.b}, ${a})`;
    }
    else
    {
        bubble.style.color = "";
    }
}

function getBubble(serverId)
{
    const id = String(serverId);

    let bubble = bubbleElements[id];

    if(!bubble)
    {
        bubble = document.createElement("div");
        bubble.classList.add("chat-bubble");
        bubble.id = `bubble-${id}`;
        bubble.dataset.serverId = id;

        bubbleElements[id] = bubble;

        chatBubbles.appendChild(bubble);
    }

    return bubble;
}

function removeBubble(serverId)
{
    const id = String(serverId);
    const bubble = bubbleElements[id] || document.getElementById(`bubble-${id}`);

    if(!bubble)
    {
        return;
    }

    if(bubble._removeTimeout)
    {
        clearTimeout(bubble._removeTimeout);
        bubble._removeTimeout = null;
    }

    if(bubble._removeTimeout2)
    {
        clearTimeout(bubble._removeTimeout2);
        bubble._removeTimeout2 = null;
    }

    bubble.classList.add('fade-out');
    bubble._removeTimeout2 = setTimeout(() =>
    {
        if(bubble && bubble.parentElement)
        {
            bubble.parentElement.removeChild(bubble);
        }

        delete bubbleElements[id];
    }, 300);
}

window.addEventListener('message', (event) =>
{
    const data = event.data;

    if(data.action === 'enableInput')
    {
        openChat()

        chatInput.style.display = 'block';
        chatInput.focus();

        charCounter.style.display = "block";
        charCounter.textContent = `0 / ${maxCharacters}`;
    }

    if(data.action === 'disableInput')
    {
        closeChat()

        chatInput.style.display = 'none';
        charCounter.style.display = "none";

        if(data.clear)
        {
            chatInput.value = '';
        }

        chatSuggestions.style.display = 'none';

        clearTimeout(window.suggestionTimeout);
    }

    if(data.action === 'addMessage')
    {
        let div = document.createElement('div');

        div.classList.add('chat-message');
        div.innerHTML = data.message.replace(/{([0-9A-Fa-f]{6})}/g, (_, color) => `<span style="color:#${color}">`) + "</span>";
        
        chatMessages.appendChild(div);
        chatMessages.scrollTop = chatMessages.scrollHeight;
    }

    if(data.action === 'clearChat')
    {
        chatMessages.innerHTML = '';
    }

    if(data.action === 'updateSuggestions')
    {
        const suggestions = data.suggestions;

        if(suggestions.length > 0 && chatInput.style.display !== 'none')
        {
            chatSuggestions.innerHTML = '';

            suggestions.forEach(cmd =>
            {
                let div = document.createElement('div');

                div.textContent = cmd;
                div.onclick = () => { chatInput.value = cmd; chatInput.focus(); };

                chatSuggestions.appendChild(div);
            });
            
            chatSuggestions.style.display = 'block';
        }
        else
        {
            chatSuggestions.style.display = 'none';
        }
    }

    if(data.action === "addChatBubble")
    {
        const bubble = getBubble(data.serverId);

        if(bubble._removeTimeout)
        {
            clearTimeout(bubble._removeTimeout);

            bubble._removeTimeout = null;
        }

        if(bubble._removeTimeout2)
        {
            clearTimeout(bubble._removeTimeout2);
            
            bubble._removeTimeout2 = null;
        }

        if(bubble.dataset.text !== data.text)
        {
            bubble.innerHTML = formatBubbleMessage(data.text);
            bubble.dataset.text = data.text;
        }

        setBubbleColor(bubble, data.color);

        bubble.classList.remove('fade-out');
        bubble.style.opacity = 0;
    }

    if(data.action === "updateChatBubbles")
    {
        data.bubbles.forEach(item =>
        {
            const bubble = bubbleElements[String(item.serverId)];

            if(!bubble)
            {
                return;
            }

            if(item.visible)
            {
                bubble.style.transform = `translate3d(${item.x * 100}vw, ${item.y * 100}vh, 0) translate(-50%, -100%)`;
                bubble.style.opacity = 1;
            }
            else
            {
                bubble.style.opacity = 0;
            }
        });
    }

    if(data.action === "showChatBubble")
    {
        const bubble = getBubble(data.serverId);

        bubble.innerHTML = formatBubbleMessage(data.text);
        bubble.dataset.text = data.text;

        setBubbleColor(bubble, data.color);

        const x = (data.screen && typeof data.screen.x === 'number') ? data.screen.x : 0.5;
        const y = (data.screen && typeof data.screen.y === 'number') ? data.screen.y : 0.5;

        bubble.style.transform = `translate3d(${x * 100}vw, ${y * 100}vh, 0) translate(-50%, -100%)`;
        bubble.style.opacity = 1;

        if(bubble._removeTimeout)
        {
            clearTimeout(bubble._removeTimeout);
        }

        bubble._removeTimeout = setTimeout(() =>
        {
            bubble.classList.add('fade-out');
            bubble._removeTimeout2 = setTimeout(() =>
            {
                if(bubble && bubble.parentElement)
                {
                    bubble.parentElement.removeChild(bubble);
                }

                delete bubbleElements[String(data.serverId)];
            }, 300);
        }, data.time || 5000);
    }

    if(event.data.action === "removeChatBubble")
    {
        removeBubble(event.data.serverId);
    }

    if(data.action === "hideChatMessages")
    {
        document.getElementById('chat-messages').style.display = "none";
    }

    if(data.action === "showChatMessages")
    {
        document.getElementById('chat-messages').style.display = "flex";
    }

    if(data.action === "setMaxCharacters")
    {
        maxCharacters = data.max || 250;

        charCounter.textContent = `0 / ${maxCharacters}`;
    }
});

chatInput.addEventListener('keydown', (e) =>
{
    setTimeout(() =>
    {
        let length = chatInput.value.length;

        if(length > maxCharacters)
        {
            chatInput.value = chatInput.value.slice(0, maxCharacters);

            length = maxCharacters;
        }

        charCounter.textContent = `${length} / ${maxCharacters}`;

        if(chatInput.value.startsWith('/'))
        {
            clearTimeout(window.suggestionTimeout);

            window.suggestionTimeout = setTimeout(() =>
            {
                fetch(`https://${GetParentResourceName()}/getSuggestions`,
                {
                    method:'POST',
                    body: JSON.stringify(
                    {
                        input: chatInput.value.slice(1)
                    }),
                    headers:
                    {
                        'Content-Type':'application/json'
                    }
                });
            }, 150);
        }
        else
        {
            chatSuggestions.style.display = 'none';
        }
    }, 0);
    
    if(e.key === 'Enter')
    {
        if(chatInput.value.length > 0)
        {
            commandHistory.push(chatInput.value);

            historyIndex = commandHistory.length;
        }

        fetch(`https://${GetParentResourceName()}/sendMessage`,
        {
            method:'POST',
            body: JSON.stringify(
            {
                message: chatInput.value
            }),
            headers:
            {
                'Content-Type':'application/json'
            }
        });
    }
    else if(e.key === 'Escape')
    {
        fetch(`https://${GetParentResourceName()}/closeInput`,
        {
            method:'POST'
        });
    }
    else if(e.key === 'ArrowUp')
    {
        if(historyIndex > 0)
        {
            historyIndex--;
        }
        
        chatInput.value = commandHistory[historyIndex] || '';
        chatInput.setSelectionRange(chatInput.value.length, chatInput.value.length);
        
        e.preventDefault();
    }
    else if(e.key === 'ArrowDown')
    {
        if(historyIndex < commandHistory.length - 1)
        {
            historyIndex++;

            chatInput.value = commandHistory[historyIndex] || '';
        }
        else
        {
            historyIndex = commandHistory.length;

            chatInput.value = '';
        }

        chatInput.setSelectionRange(chatInput.value.length, chatInput.value.length);

        e.preventDefault();
    }
});