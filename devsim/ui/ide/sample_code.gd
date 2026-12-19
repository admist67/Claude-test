# gdlint: disable=max-line-length
extends RefCounted
## The order's code on the hero's monitor, already highlighted (BBCode). Placeholder for the mock IDE.

const LINES := [
	"[color=#5f6d8f]// Шаурма у Ашота — сайт заказов[/color]",
	'[color=#ff6b9a]import[/color] [color=#aab0d0]{[/color] [color=#dfe3f2]api[/color] [color=#aab0d0]}[/color] [color=#ff6b9a]from[/color] [color=#ffd166]"./api.js"[/color]',
	"",
	"[color=#ff6b9a]const[/color] [color=#dfe3f2]menu[/color] [color=#aab0d0]= [lb][/color]",
	'  [color=#aab0d0]{[/color] [color=#dfe3f2]name[/color][color=#aab0d0]:[/color] [color=#ffd166]"Шаурма классик"[/color][color=#aab0d0],[/color] [color=#dfe3f2]price[/color][color=#aab0d0]:[/color] [color=#c39bff]250[/color] [color=#aab0d0]},[/color]',
	'  [color=#aab0d0]{[/color] [color=#dfe3f2]name[/color][color=#aab0d0]:[/color] [color=#ffd166]"Шаурма XXL"[/color][color=#aab0d0],[/color] [color=#dfe3f2]price[/color][color=#aab0d0]:[/color] [color=#c39bff]390[/color] [color=#aab0d0]},[/color]',
	'  [color=#aab0d0]{[/color] [color=#dfe3f2]name[/color][color=#aab0d0]:[/color] [color=#ffd166]"Айран"[/color][color=#aab0d0],[/color] [color=#dfe3f2]price[/color][color=#aab0d0]:[/color] [color=#c39bff]90[/color] [color=#aab0d0]},[/color]',
	"[color=#aab0d0][rb][/color]",
	"",
	"[color=#ff6b9a]function[/color] [color=#5ee0ff]renderMenu[/color][color=#aab0d0]([/color][color=#dfe3f2]items[/color][color=#aab0d0]) {[/color]",
	"  [color=#ff6b9a]for[/color] [color=#aab0d0]([/color][color=#ff6b9a]const[/color] [color=#dfe3f2]item[/color] [color=#ff6b9a]of[/color] [color=#dfe3f2]items[/color][color=#aab0d0]) {[/color]",
	'    [color=#5ee0ff]card[/color][color=#aab0d0]([/color][color=#dfe3f2]item[/color][color=#aab0d0].[/color][color=#9fd0ff]name[/color][color=#aab0d0],[/color] [color=#dfe3f2]item[/color][color=#aab0d0].[/color][color=#9fd0ff]price[/color] [color=#aab0d0]+[/color] [color=#ffd166]" ₽"[/color][color=#aab0d0])[/color]',
	"  [color=#aab0d0]}[/color]",
	"[color=#aab0d0]}[/color]",
	"",
	"[color=#ff6b9a]async function[/color] [color=#5ee0ff]order[/color][color=#aab0d0]([/color][color=#dfe3f2]cart[/color][color=#aab0d0]) {[/color]",
	'  [color=#ff6b9a]const[/color] [color=#dfe3f2]res[/color] [color=#aab0d0]=[/color] [color=#ff6b9a]await[/color] [color=#dfe3f2]api[/color][color=#aab0d0].[/color][color=#5ee0ff]post[/color][color=#aab0d0]([/color][color=#ffd166]"/order"[/color][color=#aab0d0],[/color] [color=#dfe3f2]cart[/color][color=#aab0d0])[/color]',
	'  [color=#ff6b9a]if[/color] [color=#aab0d0](![/color][color=#dfe3f2]res[/color][color=#aab0d0].[/color][color=#9fd0ff]ok[/color][color=#aab0d0])[/color] [color=#5ee0ff]showError[/color][color=#aab0d0]([/color][color=#ffd166]"Не получилось :("[/color][color=#aab0d0])[/color]',
	"  [color=#ff6b9a]return[/color] [color=#dfe3f2]res[/color][color=#aab0d0].[/color][color=#9fd0ff]json[/color][color=#aab0d0]()[/color]",
]
