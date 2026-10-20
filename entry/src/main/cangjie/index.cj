/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025-2025. All rights reserved.
 */
package ohos_app_cangjie_entry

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
    var dialogController: CustomDialogController = CustomDialogController(
        CustomDialogControllerOptions(builder: MyDialog()))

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

    func build() {
        Column() {
            Column() {
                Text("video_maxTime:")
                    .width(100.percent)
                    .fontColor(Color.RED)
                    .fontSize(15)
                TextInput(placeholder: "请输入最大剪辑时长，单位s")
                    .width(99.percent)
                    .height(50)
                    .setType(InputType.Number)
                    .fontColor(Color.BLACK)
                    .backgroundColor(Color(0xdddddd))
                    .onChange({
                        value => maxTime = value
                    })
            }
                .width(100.percent)
                .margin(5)
                .padding(5)

            Column() {
                Text("video_minTime:")
                    .width(100.percent)
                    .fontColor(Color.RED)
                    .fontSize(15)
                TextInput(placeholder: "请输入最小剪辑时长，单位s，最少1s")
                    .width(99.percent)
                    .height(50)
                    .setType(InputType.Number)
                    .fontColor(Color.BLACK)
                    .backgroundColor(Color(0xdddddd))
                    .onChange({
                        value => minTime = value
                    })
            }
                .width(100.percent)
                .margin(5)
                .padding(5)

            Column() {
                Text("video_maxCountRange:")
                    .width(100.percent)
                    .fontColor(Color.RED)
                    .fontSize(15)
                TextInput(placeholder: "请输入同屏显示数量，单位s，最少1s")
                    .width(99.percent)
                    .height(50)
                    .setType(InputType.Number)
                    .fontColor(Color.BLACK)
                    .backgroundColor(Color(0xdddddd))
                    .onChange({
                        value => maxCountRange = value
                    })
            }
                .width(100.percent)
                .margin(5)
                .padding(5)

            Column() {
                Text("thumb_width:")
                    .width(100.percent)
                    .fontColor(Color.RED)
                    .fontSize(15)
                TextInput(placeholder: "请输入缩略图宽度，单位px")
                    .width(99.percent)
                    .height(50)
                    .setType(InputType.Number)
                    .fontColor(Color.BLACK)
                    .backgroundColor(Color(0xdddddd))
                    .onChange({
                        value => thumbWidth = value
                    })
            }
                .width(100.percent)
                .margin(5)
                .padding(5)

            Column() {
                Text("pad_width:")
                    .width(100.percent)
                    .fontColor(Color.RED)
                    .fontSize(15)
                TextInput(placeholder: "请输入缩略图上下pandding的值，单位px")
                    .width(99.percent)
                    .height(50)
                    .setType(InputType.Number)
                    .fontColor(Color.BLACK)
                    .backgroundColor(Color(0xdddddd))
                    .onChange({
                        value => padWidth = value
                    })
            }
                .width(100.percent)
                .margin(5)
                .padding(5)

            Row() {
                Text("是否使用占位图:")
                    .fontColor(Color.RED)
                    .fontSize(15)
                Toggle(ToggleType.SwitchType, isOn: false)
                    .selectedColor(0xed6f21)
                    .switchPointColor(0xe5ffffff)
                    .onChange({
                        isOn: Bool => isUsePlaceholder = isOn.toString()
                    })
            }
                .width(100.percent)
                .margin(5)
                .padding(5)
                .justifyContent(FlexAlign.SpaceBetween)

            Button("设置完成，进入视频剪辑界面")
                .width(100.percent)
                .height(40)
                .margin(5)
                .padding(5)
                .onClick(
                    {
                        =>
                            var paramMap: HashMap<String, JsonValue> = HashMap<String, JsonValue>()
                            paramMap.add("maxTime", JsonValue.fromStr(maxTime))
                            paramMap.add("minTime", JsonValue.fromStr(minTime))
                            paramMap.add("maxCountRange", JsonValue.fromStr(maxCountRange))
                            paramMap.add("thumbWidth", JsonValue.fromStr(thumbWidth))
                            paramMap.add("padWidth", JsonValue.fromStr(padWidth))
                            paramMap.add("isUsePlaceholder", JsonValue.fromStr(isUsePlaceholder))

                            Router.push(url: "VideoPageView", params: JsonObject(paramMap).toString())
                    }
                )
        }
            .width(100.percent)
            .height(100.percent)
    }
}
