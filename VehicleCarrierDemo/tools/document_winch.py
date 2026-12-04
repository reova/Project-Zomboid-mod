from pathlib import Path
r=Path('VehicleCarrierDemo')
p=r/'README.md';t=p.read_text(encoding='utf-8');t=t.replace('# MAN 平板清障车与遥控绞盘 0.8.1','# MAN 平板清障车与遥控绞盘 0.9.0');t=t.replace('## 0.8.1 材质和驾驶修复','''## 0.9.0 原模型绞盘动画

牵引使用所提供模型平板前端自带的绞盘。原卷筒缠绳网格从平板中拆出，原电机、支架和导绳滚轮保留固定。挂钩使用原模型网格与贴图；连接后挂在小车前挂点，解除连接后回到原停放位置。

卷筒按实际收放的钢索长度转动，收绳和放绳方向相反，停止时不空转。绳索从原导绳口延伸，长度随牵引位置变化。卷筒与导绳口随平板升降倾斜；转角保存在车辆存档中，重进后维持停机状态。原缠绳和挂钩保留原拓扑、UV；可变长度的外放段使用匹配尺寸的三股钢索网格，分段控制。

使用方式仍为 **V → 清障车控制面板 → 放绳并连接 → 收绳/放绳/停止绞盘**。完全退出游戏程序再重启，以重新载入新增模型和脚本。

## 0.8.1 材质和驾驶修复''');t=t.replace('618流程检查','627流程检查');t=t.replace('调用游戏真实模型加载与最终变换验证位置，','新增404组原绞盘/平板姿态检查、3组斜拉绳索真实渲染朝向检查，以及收放反转、停止和读档保存卷筒转角检查。调用游戏真实模型加载与最终变换验证位置，');p.write_text(t,encoding='utf-8')
p=r/'Contents/mods/Flatbed Recovery Truck/42/mod.info';t=p.read_text(encoding='utf-8').replace('0.8.1','0.9.0');p.write_text(t,encoding='utf-8')
p=r/'build.ps1';t=p.read_text(encoding='utf-8').replace('618 flow checks','627 flow checks').replace('300 native rope moves, native render transforms','300 native rope moves, 404 native winch poses, 3 cable orientation checks, native render transforms');p.write_text(t,encoding='utf-8')
p=r/'dist/validation.log';t=p.read_text(encoding='utf-8-sig').replace('618 flow checks','627 flow checks').replace('300 native rope moves, native render transforms','300 native rope moves, 404 native winch poses, 3 cable orientation checks, native render transforms');p.write_text(t,encoding='utf-8')
p=r/'task_plan.md';p.write_text('''# 0.9.0 接入原模型绞盘与收放绳动画
- [x] 定位原平板网格内卷筒、缠绳、导绳口和挂钩
- [x] 拆出旋转缠绳与原挂钩，保留原UV及材质；原4500面无遗漏地划分为2542+1867+91
- [x] 实际绳长驱动卷筒转角，停机/反转/存档恢复
- [x] 平板坐标同步、钢索外放段与原导绳口连接
- [x] 627流程、404原生卷筒姿态及3组实际绳索方向验证；原有全套检查通过
- [ ] 游戏窗口内视觉验收（当前验证为离线渲染与游戏原生加载/变换/物理测试）
''',encoding='utf-8')
notes='''\n## 2026-09-23 原模型绞盘 0.9.0
TC0029内实际卷筒中心源坐标(.5,-25.33,14.73)，横向X轴；缠绳有效半径2.7源单位。导绳眼源坐标(3.35,-19.4,12.65)。旋转网格1867面，停放挂钩91面，固定平板2542面，总计保持原4500面。原DDS烘焙UV不变，动态外放段为匹配粗细的三股钢索。转角由相邻实际绳长差计算，并随车辆modData保存；断开时清除长度基线、保留转角。
实际BaseVehicle最终模型矩阵验证揭示旧钢缆yaw/pitch使用错误Euler顺序；已按游戏rotateXYZ及Y角反向约定求解，3组偏心/倾斜目标通过。404组卷筒随平板姿态通过，627流程检查通过，含转角/长度关系、停止、放绳反转、读档保留和原挂钩恢复。游戏窗口视觉效果尚未实际验收。
'''
for n in ['findings.md','progress.md','source-assets/supplied-flatbed/CONVERSION.md']:
 p=r/n;p.write_text(p.read_text(encoding='utf-8')+notes,encoding='utf-8')
