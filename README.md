# custom-chat
A FiveM custom chat inspired by SA-MP with such as some roleplay commands for QBox framework

## Optional Requirement
[dvn-typing](https://github.com/devindevelopments/dvn-typing) - For Typing Indicator

If you don't want to use this, set `Config.EnableTypingIndicator` to `false` in `config.lua`.

## Features

| Command | Params | Feature |
| --- | --- | --- |
| `/b` | `Message` | Local OOC (Out of Character) chat |
| `/me` | `Action` | Describe action in chatbox |
| `/do` | `ACtion` | Describe action in chatbox |
| `/ame` | `Action` | Describe action as bubble above character head |
| `/pm` | `Player` `Message` | Private message for other player or yourself |
| `/pmconfig` | `Feature` `On/Off` | Configure private message feature *(Only for admin)* |
| `/clear` | --- | Clear your chat box |

## Exports 
```
exports['custom-chat']:SendClientMessage(target, msg)
TriggerServerEvent('custom-chat:showBubble', target, msg, color, range, duration)
```

## Installation

1. Delete `qbx_chat_theme` from `[qbx]/qbx_chat_theme`
2. Go into your server.cfg and edit `set resources_useSystemChat` to `false` and `setr qbx:enableBridge` to `true`

## Preview
![preview](https://cdn.discordapp.com/attachments/1300094726179000491/1413301927621558443/Screenshot_2025-09-05_060439.png?ex=68fa0ebd&is=68f8bd3d&hm=3ff9f8441fa88d7d590fc8ac626fcb194501f6e7f9055a58f0e8d850f2327a19&)
