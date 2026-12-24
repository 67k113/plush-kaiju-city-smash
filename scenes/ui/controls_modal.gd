extends ColorRect

signal back
const UI=preload("res://scenes/ui/channel.gd")
var primary:Button

func _ready():
	var sheet=UI.card(UI.canvas(self,1510,940),Rect2(0,0,1510,940),UI.NAVY,UI.LINE,24)
	UI.title(sheet,"FIELD GUIDE    /    01","操作图鉴",1510)
	primary=UI.btn(sheet,Rect2(1230,44,224,72),"返回",back.emit,true,28)
	var rows=[
		["W A S D","左摇杆","向镜头方向移动，踩扁沿途街车"],
		["鼠标  /  中键","右摇杆  /  R3","旋转视角  /  镜头回正"],
		["左键","X","按住连拳，持车时按住瞄准、松开投掷"],
		["空格","A","跳跃，被钩住时连按三次挣脱"],
		["右键","B","地面横扫，跳起后按下肚皮拍"],
		["F","RT","靠近红色车头的油罐车，抓起"],
		["Q","LB","轻点飞荡或脱困，按住精瞄、松开发射"],
		["E","RB","启动已拾取的 50 吨铁球，横扫 7 秒"],
		["Esc  /  Tab","Start  /  Back","暂停游戏  /  跳过实训提示"]]
	for col in 2:
		var x=48+col*716
		UI.text(sheet,Rect2(x,153,678,50),"键盘与鼠标" if col==0 else "手柄",26,UI.MINT if col==0 else UI.GOLD)
		for i in rows.size():
			var row=rows[i]
			var y=213+56*i
			UI.card(sheet,Rect2(x,y,179,45),UI.BLUE,UI.LINE,6,1)
			UI.text(sheet,Rect2(x,y,179,45),row[col],22,UI.MINT if col==0 else UI.GOLD,1)
			UI.text(sheet,Rect2(x+194,y,494,45),row[2],22,UI.PAPER,0,500)
	UI.bar(sheet,Rect2(46,735,1418,2),UI.LINE)
	var tips=["打穿写字楼底层相邻两格，\n上半截会朝缺口倾倒。","钢缆缠身时轻点抓钩，\n一次解开所有锚索。","把油罐车投向白色储油罐，\n一击引发港口三连爆。"]
	for i in 3:
		var x=48+478*i
		UI.card(sheet,Rect2(x,770,451,121),UI.BLUE,UI.LINE,10,1)
		UI.text(sheet,Rect2(x+21,779,74,99),"0%d"%(i+1),36,UI.GOLD)
		UI.text(sheet,Rect2(x+97,778,351,103),tips[i],23)
