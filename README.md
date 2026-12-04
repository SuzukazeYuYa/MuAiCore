## 安装
1.下载本仓库内容，将2个文件夹MuAiCore和TensorReactions放入 \Minionapp\Bots\FFXIVMinion64\LuaMods 中覆盖即可。
<img width="918" height="390" alt="image" src="https://github.com/user-attachments/assets/51ec7fd3-67db-46c4-b070-1fbeec8316ca" />

<br>2.进入游戏并注入之后，在profiler中添加 MuAiCore
<br>$${\color{red}注意，请勿使用名称为“Optifine”配置文件，这个配置无法添加，如一定要使用，请克隆一个！}$$
<br>![image](https://github.com/user-attachments/assets/3b6e7b7c-1365-47fa-b066-383b4a7b4e3f)
<br>重新加载后会得到如下
<br><img width="465" height="471" alt="image" src="https://github.com/user-attachments/assets/7ee15be2-4719-44dd-adb6-8c0d06e91d93" />
<br>可以通过点击这里开启插件页面，当然这与使用快捷键打开时一样的（如果你没有proflier跳过此步骤）
<br>$${\color{red}3.继承对应的时间轴等详见下面的 副本支持模块的说明。}$$
<br>$${\color{red}4.请严格检查继承关系，观察时间节点是否有重复内容，出现重复将导致大量指路BUG!}$$
##  更新
可以通过如下方式进行插件/时间轴更新：
<br>1.纯覆盖式重装，下载本仓库内容覆盖即可。
<br>2.游戏内通过本工具UI进行更新。
<br>![image](https://github.com/user-attachments/assets/a817bf0b-e0f6-4bb7-ac60-3bae417ea936)
<br>$${\color{red}如果你想使用游戏内更新，请勿随意更改文件路径}$$
<br>确认后会在后台下载、解压并安装。基本设置页会显示进度，安装成功后会在脱战且切图结束时自动重载。
<br>$${\color{red}本仓库提交记录即为更新日志，查看方式如下，请根据日志内容判断当前版本！}$$
<img width="912" height="309" alt="image" src="https://github.com/user-attachments/assets/a0340bcd-8d44-400e-b142-feb900975a93" />
<br>3.注入 Minion 并加载 MuAiCore 后，插件会检查所选分支的版本。主分支有新版时，点击“点击此处进行更新”。String 分支点击“更新 String 分支”。如果出现更新确认窗口，确认后开始安装。安装成功后插件会触发 Reload。

### 更新分支（String 分支新增）

在“基本”设置中选择“更新分支”。新配置和没有该选项的旧配置默认使用 Muai主分支 `main`，可继续选择 GitHub 或腾讯云下载源。

选择“String 测试分支”并确认提醒后，后续更新改为从本仓库的 `String` 分支下载。此分支有时是测试版本，可能出现 bug，但可以提前体验最新功能；目前仅支持 GitHub 下载。切换只保存选择，实际覆盖须点击更新按钮。String 分支的版本号相同也可能有新提交，可点击“更新 String 分支”获取最新内容；其更新日志链接指向该分支的提交记录。

GitHub 分支名已统一为 `String`。已保存的旧分支名 `dmu-String` 或 `dmu_string` 会迁移为 `String`，保留原下载源偏好。

String 发布版本显示为“作者整数版本.String 修订号”，例如 `353.1`、`353.2`、`353.10`。每成功发布一次，String 修订号递增一次。整数版本仅随 Muai 主分支作者更新。合入新的作者整数版本后，下一次 String 发布从该整数版本的 `.1` 开始。整数与修订号分别保存和比较，`.10` 不会被当作 `.1`。

切回 `main` 时会再次提醒：下次更新将使用 Muai主分支脚本，String 的额外功能会被替换，但更新设置和分支选择入口会继续保留。之后仍可在“基本”设置中选择 String 测试分支、确认提醒并进行更新，无需手动重装。两种分支更新都使用安装事务和失败回滚，保留本地配置。

已安装 String 修订版时，即使作者整数版本相同，选择 `main` 后也会显示当前 String 版本、主分支在线版本和更新按钮。

更新渠道由 `UpdateChannels.lua`、`AsyncHttp.lua` 和安装器维护。安装主分支时保留这三个组件，并把入口接入新下载的作者界面。入口无法可靠接入时，安装器会在修改当前安装前终止。

当前 String 的地火求解和配置比较使用 Lua 5.1。使用 v4 安装器的用户可直接在游戏内更新，首次更新会清理退役 Lua 文件并安装 v5。下一次由 v5 执行的更新会清理旧启动脚本和原生二进制。

## 支持副本
<br>具体继承关系查看UI【副本】页签内说明
<br>1、老绝：绝亚、龙诗、绝欧，国服野队一套攻略无设置
<br>2、绝伊甸，国服/日服，野队一套攻略都支持，支持绝大部分DIY打法
<br>3、M11S，M12S，国服野队一套攻略，全局
<br>&emsp;门神：https://docs.qq.com/doc/DUHZiZU54ZGx5eGZV?nlc=1
<br>&emsp;本体：https://docs.qq.com/doc/DUEVnSkFnU0hqdHRt
<br>4、异闻商客奇谭，野队一套攻略（MMW全2）
<br>5、妖星乱舞绝境战，国服野队一套攻略，部分内容和常见微调打法支持调整。
## 免责声明
本仓库内容仅供交流学习使用，如侵犯到您的权益，请及时联系！收到联系并确认有相关问题后，会在24小时内删除本页内容。



