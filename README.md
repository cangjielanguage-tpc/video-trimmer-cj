<div align="center">
<h1>video-trimmer-cj</h1>
</div>

<p align="center">
<img alt="" src="https://img.shields.io/badge/release-v2.0.0-brightgreen" style="display: inline-block;" />
<img alt="" src="https://img.shields.io/badge/build-pass-brightgreen" style="display: inline-block;" />
<img alt="" src="https://img.shields.io/badge/cjc-v1.1.3-brightgreen" style="display: inline-block;" />
<img alt="" src="https://img.shields.io/badge/cjcov-NA-brightgreen" style="display: inline-block;" />
<img alt="" src="https://img.shields.io/badge/project-open-brightgreen" style="display: inline-block;" />
</p>

## 介绍

video-trimmer-cj是一个提供对mp4、avi、mkv、wmv格式视频剪辑能力的三方库。

### 效果展示

### 特性

- 🚀 支持视频剪辑

## 软件架构

### 源码目录

```shell
/video-trimmer-cj            # 项目根目录
├── doc                      # 文档目录
│   ├── assets               # 文档资源目录
│   └── feature_api.md       # API接口文档
├── entry                    # 示例代码文件夹
├── videotrimmer             # videotrimmer库文件夹
│    └─ src/main/cangjie     # 核心代码                 
├── README.md                # 安装使用方法      
```

### 接口说明

主要类和函数接口说明详见 [API](./doc/feature_api.md)

### 编译构建

1.module方式引入

1. 克隆下载项目
2. 将 videotrimmer 模块拷贝到应用项目下
3. 修改自身应用 entry 下的 oh-package.json5 文件，在 dependencies 字段添加 "videotrimmer": "file:../videotrimmer"
```shell
{
  "name": "entry",
  "version": "1.0.0",
  "description": "Please describe the basic information.",
  "main": "",
  "author": "",
  "license": "",
  "dependencies": {
    "@cangjie-tpc/videotrimmer": "file:../videotrimmer"
  }
}
```
4. 修改自身应用 entry/src/main/cangjie 下的 cjpm.toml 文件，在 [dependencies] 字段下添加 videotrimmer 依赖。
```shell
[dependencies]
  videotrimmer = {path = "../../../../videotrimmer/src/main/cangjie", version = "1.0.0"}
```
或
```shell
[dependencies]
  [dependencies.videotrimmer]
    path = "../../../../videotrimmer/src/main/cangjie"
    version = "1.0.0"
```

5. 在项目中引用
```cangjie
  import videotrimmer.*
```

2.三方库方式引入
1. 目标工程把 video-trimmer-cj 依赖库作为 git submodule 引入
```
> cd $工程根目录
> mkdir third-party
> cd third-party
> git submodule add "https://gitcode.com/Cangjie-TPC/video-trimmer-cj.git"
```
2. 修改自身应用 entry/src/main/cangjie 下的 cjpm.toml 文件，添加依赖
```
[dependencies]
  videotrimmer = {path = "../../../../third-party/video-trimmer-cj/videotrimmer/src/main/cangjie", version = "1.0.0"}
```
或
```
[dependencies]
  [dependencies.videotrimmer]
    path = "../../../../third-party/video-trimmer-cj/videotrimmer/src/main/cangjie"
    version = "1.0.0"
```

3. 在项目中引用
```cangjie
import videotrimmer.*
```

## 使用说明

## 接口说明

| 使用方法                  | 类型      | 相关描述                |
|-----------------------|---------|---------------------|
| onStartTrim              | 回调函数    | 开始剪辑                |
| onFinishTrim             | 回调函数      | 完成剪辑                |
| onCancel                 | 回调函数      | 取消剪辑                |
| onStartLoad              | 回调函数      | 开始加载视频帧             |
| onFinishLoad             | 回调函数      | 完成加载视频帧             |
| VIDEO_MAX_TIME              | Float64 | 最大剪辑时间              |
| VIDEO_MIN_TIME              | Float64 | 最小剪辑时间              |
| MAX_COUNT_RANGE              | Float64 | seekBar的区域内一共有多少张图片 |
| THUMB_WIDTH              | Float64 | 缩略图宽度               |
| PAD_LINE_WIDTH              | Float64 | 线宽度                 |
| frameBackground              | Color   | 帧背景色                |

### 功能示例
#### 视频剪辑 功能示例

功能示例描述:      
加载视频文件，进行视频剪辑。

```cangjie
import ohos.base.*
import ohos.component.*
import ohos.state_manage.*
import ohos.state_macro_manage.*

import ohos.image.PixelMap

import videotrimmer.*
import ohos.router.Router
import ohos.hilog.Hilog
import ohos.resource_manager.*

import std.convert.*
import std.collection.HashMap
import stdx.encoding.json.*

@Entry
@Component
class EntryView {
    var dialogController: CustomDialogController = CustomDialogController(CustomDialogControllerOptions(builder: MyDialog()))
    
    // 最大剪辑时长
    var maxTime: String = "10.0"
    // 最小剪辑时长
    var minTime: String = "3.0"
    // 同屏显示数量
    var maxCountRange: String = "10.0"

    // 缩略图宽度
    var thumbWidth: String = "30.0"
    // 缩略图上下缩进
    var padWidth: String = "10.0"
    // 是否使用占位图
    var isUsePlaceholder: String = "false"

    protected override func aboutToAppear() {
    }

    protected override func aboutToDisappear() {

    }

    @State
    var message: String = "Hello Cangjie"
    func build() {
        Column() {
            Column() {
                Text("video_maxTime:").width(100.percent).fontColor(Color.RED).fontSize(15)
                TextInput(placeholder: "请输入最大剪辑时长，单位s")
                    .width(99.percent)
                    .height(50)
                    .setType(InputType.Number)
                    .fontColor(Color.BLACK)
                    .backgroundColor(Color(0xdddddd))
                    .onChange({
                        value => maxTime = value
                    })
            }.width(100.percent).margin(5).padding(5)

            Column() {
                Text("video_minTime:").width(100.percent).fontColor(Color.RED).fontSize(15)
                TextInput(placeholder: "请输入最小剪辑时长，单位s，最少1s")
                    .width(99.percent)
                    .height(50)
                    .setType(InputType.Number)
                    .fontColor(Color.BLACK)
                    .backgroundColor(Color(0xdddddd))
                    .onChange({
                        value => minTime = value
                    })
            }.width(100.percent).margin(5).padding(5)

            Column() {
                Text("video_maxCountRange:").width(100.percent).fontColor(Color.RED).fontSize(15)
                TextInput(placeholder: "请输入同屏显示数量，单位s，最少1s")
                    .width(99.percent)
                    .height(50)
                    .setType(InputType.Number)
                    .fontColor(Color.BLACK)
                    .backgroundColor(Color(0xdddddd))
                    .onChange({
                        value =>
                            maxCountRange = value
                    })
            }.width(100.percent).margin(5).padding(5)

            Column() {
                Text("thumb_width:").width(100.percent).fontColor(Color.RED).fontSize(15)
                TextInput(placeholder: "请输入缩略图宽度，单位px")
                    .width(99.percent)
                    .height(50)
                    .setType(InputType.Number)
                    .fontColor(Color.BLACK)
                    .backgroundColor(Color(0xdddddd))
                    .onChange({
                        value => thumbWidth = value
                    })
            }.width(100.percent).margin(5).padding(5)

            Column() {
                Text("pad_width:").width(100.percent).fontColor(Color.RED).fontSize(15)
                TextInput(placeholder: "请输入缩略图上下pandding的值，单位px")
                    .width(99.percent)
                    .height(50)
                    .setType(InputType.Number)
                    .fontColor(Color.BLACK)
                    .backgroundColor(Color(0xdddddd))
                    .onChange({
                        value => padWidth = value
                    })
            }.width(100.percent).margin(5).padding(5)

            Row() {
                Text("是否使用占位图:").fontColor(Color.RED).fontSize(15)
                Toggle(ToggleType.SwitchType, isOn: false)
                    .selectedColor(0xed6f21)
                    .switchPointColor(0xe5ffffff)
                    .onChange({isOn: Bool =>
                        isUsePlaceholder = isOn.toString()
                    })
            }.width(100.percent).margin(5).padding(5).justifyContent(FlexAlign.SpaceBetween)

            Button("设置完成，进入视频剪辑界面").width(100.percent).height(40).margin(5).padding(5).onClick({
                =>
                    var paramMap: HashMap<String, JsonValue> = HashMap<String, JsonValue>()
                    paramMap.add("maxTime", JsonValue.fromStr(maxTime))
                    paramMap.add("minTime", JsonValue.fromStr(minTime))
                    paramMap.add("maxCountRange", JsonValue.fromStr(maxCountRange))
                    paramMap.add("thumbWidth", JsonValue.fromStr(thumbWidth))
                    paramMap.add("padWidth", JsonValue.fromStr(padWidth))
                    paramMap.add("isUsePlaceholder", JsonValue.fromStr(isUsePlaceholder))

                    Router.push(url: "VideoPageView", params: JsonObject(paramMap).toString())
            })

        }.width(100.percent).height(100.percent)
    }
}

```

```cangjie

import ohos.base.*
import ohos.component.*
import ohos.state_manage.*
import ohos.state_macro_manage.*
import ohos.image.PixelMap
import videotrimmer.*
import ohos.router.Router
import ohos.hilog.Hilog
import ohos.resource_manager.*
import stdx.encoding.json.*
import std.convert.*
import ohos.prompt_action.PromptAction

@Entry
@Component
class VideoPageView {
    var dialogController: CustomDialogController = CustomDialogController(CustomDialogControllerOptions(builder: MyDialog()))
    var videoPlay: AppResource = @r(app.media.ic_video_pause_black)
    var videoPause: AppResource = @r(app.media.ic_video_play_black)
    var videoThumbHandle: AppResource = @r(app.media.ic_video_thumb_handle)

    // 最大剪辑时长
    var maxTime: Float64 = 0.0
    // 最小剪辑时长
    var minTime: Float64 = 0.0
    // 同屏显示数量
    var maxCountRange: Float64 = 0.0

    // 缩略图宽度
    var thumbWidth: Float64 = 0.0
    // 上下缩略图边界广度
    var padWidth: Float64 = 0.0
    // 帧背景颜色
    var frameBackground: Color = Color.BLACK
    // 是否使用占位图
    var isUsePlaceholder: Bool = false
    // 帧占位
    var framePlaceholder: ?PixelMap = None
    // 源文件路径
    var filePath: String = "/data/storage/el2/base/haps/entry/files/input.mp4"
    // 裁剪后生成的文件路径
    var outPath: String = ""

    @State
    var videoTrimmerOption: VideoTrimmerOption = VideoTrimmerOption()
    @State
    var aboutToAppearOver: Bool = false

    protected override func aboutToAppear() {
        // 获取上一界面传递的参数
        var routerData = Router.getParams()
        if (let Some(params) <- routerData) {
            getRouterDate(params)
        }
        // 更新配置信息
        updateOptions()
    }

    protected override func aboutToDisappear(): Unit {
    }

    @State
    var message: String = "Hello Cangjie"
    func build() {
        Column {
            if (aboutToAppearOver) {
                VideoTrimmerView(videoTrimmerOption: videoTrimmerOption, videoPlayIcon: videoPlay, videoPauseIcon: videoPause, videoThumbHandleIcon: videoThumbHandle)
            } else {
            }
        }.width(100.percent).height(100.percent)
    }

    func updateOptions(): Unit {
    	var tempOption: VideoTrimmerOption = VideoTrimmerOption()

        tempOption.srcFilePath = "/data/storage/el2/base/haps/entry/files/input.mp4"

        // 5个监听方法赋值
        tempOption.onStartTrim = onStartTrim
        tempOption.onFinishTrim = onFinishTrim
        tempOption.onCancel = onCancel
        tempOption.onStartLoad = onStartLoad
        tempOption.onFinishLoad = onFinishLoad

        // 其他参数赋值
        tempOption.VIDEO_MAX_TIME = maxTime
        tempOption.VIDEO_MIN_TIME = minTime
        tempOption.MAX_COUNT_RANGE = maxCountRange
        tempOption.THUMB_WIDTH = thumbWidth
        tempOption.PAD_LINE_WIDTH = padWidth
        tempOption.frameBackground = frameBackground
        if (isUsePlaceholder) {
        	tempOption.framePlaceholder = framePlaceholder
        } else {
        	tempOption.framePlaceholder = None
        }
        
        tempOption.srcFilePath = filePath
        videoTrimmerOption = tempOption
        aboutToAppearOver = true
    }


    // 监听方法 -----------------
    func onStartTrim() {
        Hilog.error(0, "video", "-------> 开始裁剪")
        dialogController.`open`()
    }

    func onFinishTrim(isSuccess: Bool, trimPath!: String = "") {
        // 打印裁剪后的保存路径
        Hilog.error(0, "video", "-------> 裁剪成功 path = ${outPath}")
        if (isSuccess) {
        	outPath = trimPath
        }
        dialogController.close()
        PromptAction.showToast(message: "裁剪成功 path = ${outPath}")
    }

    func onCancel() {
        Hilog.error(0, "video", "-------> 用户取消")
        Router.back()
    }

    func onStartLoad() {
        Hilog.error(0, "video", "-------> 开始获取帧数据")
        dialogController.`open`()
    }

    func onFinishLoad() {
        Hilog.error(0, "video", "-------> 获取帧数据结束")
        dialogController.close()
    }

    // 处理上一界面传递的参数
    func getRouterDate(params: String): Unit {
        var paramsJson: JsonObject = JsonObject.fromStr(params).asObject()
        if (let Some(value) <- paramsJson.get("maxTime")) {
            var tmpString = Float64.tryParse(value.toString())
            if (let Some(tmpFloat) <- tmpString) {
                maxTime = tmpFloat
            }
        }

        if (let Some(value) <- paramsJson.get("minTime")) {
            var tmpString = Float64.tryParse(value.toString())
            if (let Some(tmpFloat) <- tmpString) {
                minTime = tmpFloat
            }
        }

        if (let Some(value) <- paramsJson.get("maxCountRange")) {
            var tmpString = Float64.tryParse(value.toString())
            if (let Some(tmpFloat) <- tmpString) {
                maxCountRange = tmpFloat
            }
        }

        if (let Some(value) <- paramsJson.get("thumbWidth")) {
            var tmpString = Float64.tryParse(value.toString())
            if (let Some(tmpFloat) <- tmpString) {
                thumbWidth = tmpFloat
            }
        }

        if (let Some(value) <- paramsJson.get("padWidth")) {
            var tmpString = Float64.tryParse(value.toString())
            if (let Some(tmpFloat) <- tmpString) {
                padWidth = tmpFloat
            }
        }

        if (let Some(value) <- paramsJson.get("thumbWidth")) {
            var tmpString = Float64.tryParse(value.toString())
            if (let Some(tmpFloat) <- tmpString) {
                thumbWidth = tmpFloat
            }
        }

        if (let Some(value) <- paramsJson.get("isUsePlaceholder")) {
            var tmpString = Bool.tryParse(value.toString())
            if (let Some(tmpBool) <- tmpString) {
                isUsePlaceholder = tmpBool
            }
        }

    }
}

@CustomDialog
class MyDialog {
    var controller: Option<CustomDialogController> = Option.None
    func build() {
        Stack() {
            Column() {
                LoadingProgress().color(Color.BLUE).width(100)
            }
        }.width(200).height(200)
    }
}
```

## 约束与限制
在下述版本验证通过：

    DevEco Studio 6.1.1 Release(6.1.1.280) 
 
    SdkVersion需使用20及以上版本

## 开源协议
本项目基于 [Apache License 2.0](./LICENSE)，请自由的享受和参与开源。

## 参与贡献

欢迎给我们提交PR，欢迎给我们提交Issue，欢迎参与任何形式的贡献。