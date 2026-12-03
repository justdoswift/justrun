extends RefCounted

## 口供表：回家时能说的话。能不能说出口，取决于你在外面拿到了什么、洗掉了什么。
## 全部是数据，加一天新借口不用改代码。

const QUESTIONS := [
	{"id": "where", "ask": "去哪了？", "opts": ["homework", "ball", "friend_home", "makeup", "silent"]},
	{"id": "who", "ask": "跟谁一块儿？", "opts": ["alone", "liqiang", "classmate", "silent"]},
	{"id": "why", "ask": "怎么这么晚才回？", "opts": ["traffic", "teacher", "helped", "forgot", "silent"]},
]

const OPTIONS := {
	"homework": {
		"text": "在教室写作业",
		"requires": ["has_book"],
		"conflicts": ["smoke"],
	},
	"ball": {
		"text": "去后操场打球了",
		"conflicts": ["smoke", "coins", "oil"],
	},
	"friend_home": {
		"text": "去李强家了",
		"requires": ["friend_help"],
		"conflicts": ["smoke"],
	},
	"makeup": {
		"text": "学校补课",
		"requires": ["has_notice"],
		"conflicts": ["smoke", "coins"],
	},
	"alone": {
		"text": "就我一个",
	},
	"liqiang": {
		"text": "跟李强",
		"requires": ["friend_help"],
		"conflicts": ["smoke"],
	},
	"classmate": {
		"text": "跟王磊他们",
	},
	"traffic": {
		"text": "路上修路，绕了一圈",
	},
	"teacher": {
		"text": "老师拖堂了",
		"needs": {"where": ["homework", "makeup"]},
	},
	"helped": {
		"text": "帮李强搬东西",
		"requires": ["friend_help"],
		"needs": {"who": ["liqiang"]},
	},
	"forgot": {
		"text": "玩忘了时间",
	},
	"silent": {
		"text": "不吭声",
	},
}

## 三句话之间自己打自己
const CONFLICTS := [
	["makeup", "alone"],
	["ball", "teacher"],
	["friend_home", "traffic"],
]

const REQUIRE_HINT := {
	"has_book": "书包里没有作业本",
	"has_notice": "手里没有补课通知单",
	"friend_help": "李强今天值日，不会替你圆",
}


static func option_text(id: String) -> String:
	return OPTIONS.get(id, {}).get("text", id)


## 这条口供能不能说出口
static func available(id: String, ctx: Dictionary) -> bool:
	if not OPTIONS.has(id):
		return false
	for req in OPTIONS[id].get("requires", []):
		if not ctx.get(req, false):
			return false
	return true


## 说不出口的原因，给灰掉的选项用
static func why_not(id: String, ctx: Dictionary) -> String:
	for req in OPTIONS.get(id, {}).get("requires", []):
		if not ctx.get(req, false):
			return REQUIRE_HINT.get(req, "说不出口")
	return ""


static func question_label(qid: String) -> String:
	for q in QUESTIONS:
		if q["id"] == qid:
			return q["ask"]
	return qid
