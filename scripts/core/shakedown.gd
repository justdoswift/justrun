extends RefCounted

## 黄毛劫道：给钱 / 动手 / 跑。纯函数，roll 由调用方传入，headless 可测。
## 结果只吐数值变化，由 street_run 落到 game 上。

const TITLE := "黄毛：站住。把钱拿出来。"
const OPTIONS := ["pay", "fight", "run"]

const PAY := 3.0
const FIGHT_MIN_HP := 30.0


static func label(id: String) -> String:
	match id:
		"pay":
			return "给钱，破财免灾"
		"fight":
			return "动手，抢回来"
		"run":
			return "跑"
	return id


static func available(id: String, ctx: Dictionary) -> bool:
	if id == "fight":
		return float(ctx.get("hp", 0.0)) >= FIGHT_MIN_HP
	return OPTIONS.has(id)


static func reason_for(id: String, ctx: Dictionary) -> String:
	if id == "fight" and not available(id, ctx):
		return "命不够，打不动"
	return ""


## choice: pay / fight / run；roll 是 0..1 的随机数，测试里传固定值
static func resolve(choice: String, ctx: Dictionary, roll: float) -> Dictionary:
	var money := float(ctx.get("money", 0.0))
	var hp := float(ctx.get("hp", 100.0))
	var out := {
		"title": "",
		"text": "",
		"money": 0.0,
		"hp": 0.0,
		"happy": 0.0,
		"suspicion": 0,
		"beaten": false,
	}

	match choice:
		"pay":
			var paid := minf(PAY, money)
			out["money"] = -paid
			out["happy"] = -10.0 if paid >= PAY else -6.0
			out["title"] = "破财免灾"
			if paid > 0.0:
				out["text"] = "你把兜里的 %d 块钱递过去。黄毛数了数，让开了。" % int(paid)
			else:
				out["text"] = "黄毛把你兜翻了个底朝天，一分钱也没有。"
		"fight":
			if hp < FIGHT_MIN_HP:
				out["title"] = "打不动"
				out["text"] = "你腿都软了，书包都抡不起来。"
				return out
			var chance := clampf(0.35 + (hp - FIGHT_MIN_HP) / 200.0, 0.35, 0.70)
			out["suspicion"] = 1
			if roll < chance:
				out["money"] = 3.0
				out["happy"] = 5.0
				out["beaten"] = true
				out["title"] = "打服了"
				out["text"] = "你抡起书包砸在他胳膊上。黄毛骂了一句，把三块钱扔在地上走了。"
			else:
				out["hp"] = -15.0
				out["money"] = -5.0
				out["happy"] = -15.0
				out["title"] = "挨了一顿"
				out["text"] = "你扑上去，被他一脚踹在肚子上。兜里的钱掉了。"
		"run":
			if roll < 0.5:
				out["happy"] = 5.0
				out["title"] = "甩掉了"
				out["text"] = "你钻进巷子，翻过矮墙。身后传来黄毛的骂声。"
			else:
				out["hp"] = -8.0
				out["money"] = -3.0
				out["happy"] = -5.0
				out["title"] = "没跑掉"
				out["text"] = "你刚转身，后领就被拽住了。"
	return out
