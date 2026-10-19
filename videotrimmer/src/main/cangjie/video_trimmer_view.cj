/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025-2025. All rights reserved.
 */
package videotrimmer

import ohos.base.*
import ohos.component.*
import ohos.state_manage.*
import ohos.state_macro_manage.*
import std.collection.ArrayList
import ohos.hilog.Hilog
import ohos.resource_manager.AppResource
import ohos.multimedia_media.AVPlayer
import ohos.multimedia_media.AVPlayerCallbackType
import ohos.multimedia.audio.InterruptMode
import ohos.multimedia_media.createAVPlayer
import ohos.multimedia_media.VideoScaleType
import ohos.multimedia_media.AVPlayerState
import std.math.ceil
import ohos.multimedia_media.PlaybackSpeed as MediaPlaybackSpeed
import ohos.multimedia_media.StateChangeReason
import ohos.multimedia_media.OnAVPlayerStateChangeHandle
import ohos.multimedia_media.OnBufferingUpdateHandler
import ohos.multimedia_media.BufferingInfoType
import ohos.multimedia_media.OnVideoSizeChangeHandler
import ohos.multimedia.audio.InterruptEvent
import ohos.file_fs.File
import ohos.file_fs.FileFs
import ohos.file_fs.OpenMode
import ohos.image.PixelMap
import mp4parser.MP4Parser
import std.time.DateTime
import ohos.ability.AbilityContext
import mp4parser.FrameOption
import ohos.image.InitializationOptions
import ohos.image.createImageSource
import ohos.image.createPixelMap
import ohos.image.Size
import ohos.image.PixelMapFormat
import ohos.image.Region
import ohos.image.DecodingOptions
import std.math.floor
import ohos.concurrency.launch
import std.fs.File as File1
import std.fs.FileInfo
import std.fs.Directory
import std.fs.remove

@Component
public class VideoTrimmerView {
    @Watch[watchVideoTrimmerOption]
    @Link
    var videoTrimmerOption: VideoTrimmerOption
    @State
    var scroller: Scroller = Scroller()
    @Link
    var videoPlayIcon: AppResource
    @Link
    var videoPauseIcon: AppResource
    @Link
    var videoThumbHandleIcon: AppResource
    @State
    var mRangSeekBarOption: RangSeekBarOption = RangSeekBarOption(0.0, 10.0 * 1000.0, 3.0, 10.0, 10.0, 30.0, 10.0)

    // 进度条左侧位置
    var mLeftProgressPos: Float64 = 0.0
    // 进度条右侧位置
    var mRightProgressPos: Float64 = 10.0
    // 红色播放进度条位置
    var mRedProgressBarPos: Float64 = 0.0
    // 视频容器父组件高度
    var mVideoParentHeight: Float64 = 0.0
    // 视频容器父组件宽度
    var mVideoParentWidth: Float64 = 0.0
    // seek bar 宽度
    var mSeekBarWidth: Float64 = 0.0
    // seek bar 高度
    var mSeekBarHeight: Float64 = 0.0
    // 视频总时长
    var mDuration: Float64 = 0.0
    // 是否是restore
    var isFromRestore: Bool = false

    // 视频播放器
    private var avPlayer: ?AVPlayer = None
    // XComponent id
    private var surfaceID: String = ""
    // XComponent 控制器
    private var mXcomponentController: XComponentController = XComponentController()
    // XComponent 加载状态
    private var isLoaded: Bool = false
    // 播放状态记录
    private var mMediaPlayerStatus: MediaPlayerStatus = MediaPlayerStatus()

    private var startTruncationTime: Float64 = 0.0
    private var endTruncationTime: Float64 = 0.0

    private var isNext: Bool = true
    private var fdHead: String = 'fd://'
    private var fdPath: String = ''
    private var fd: Int32 = -1
    private var onReadNext: () -> Unit = {=>}

    @State
    var hintText: String = "提示信息"
    @State
    var ratio: Float64 = 1.0
    @State
    var currentTime: String = "0"
    @State
    var durationTimeText: String = "100"
    @State
    var setValue: Float64 = 0.0
    @State
    var isLoop: Bool = false
    @State
    var videoName: String = ''
    @State
    var isSpeed: Bool = false
    @State
    var descriptionValue: String = ""
    @State
    var isBuffering: Bool = false
    @State
    var speedTag: Int64 = 1
    @State
    var scaleTag: Int64 = 0
    @State
    var VIDEO_MAX_TIME: Float64 = 10.0 // 10秒
    @State
    var VIDEO_MIN_TIME: Float64 = 3.0 // 最小剪辑时间3s
    @State
    var MAX_COUNT_RANGE: Float64 = 10.0 //seekBar的区域内一共有多少张图片
    @State
    var THUMB_WIDTH: Float64 = 30.0
    @State
    var PAD_LINE_WIDTH: Float64 = 10.0

    @State
    var isPausePreview: Bool = true

    @State
    var mWidth: Float64 = 0.0
    @State
    var mListData: ThumbContentDataSource = ThumbContentDataSource(ObservedArrayList<ThumbContent>())

    private var isTrimming: Bool = false
    var videoThumbWidth: Int32 = 0
    var videoThumbHeight: Int32 = 0
    var px2vpValue: Float64 = 0.0
    var seekBarCallBack: Option<SeekBarCallBackImpl> = Option<SeekBarCallBackImpl>.None

    protected override func aboutToAppear(): Unit {
        var value = 1.vp
        px2vpValue = vp2px(value)
            .getOrThrow()
            .value
        VIDEO_MAX_TIME = 10.0 // 最大剪辑10秒
        VIDEO_MIN_TIME = 3.0 // 最小剪辑时间3s
        MAX_COUNT_RANGE = 10.0 //seekBar的区域内一共有多少张图片
        THUMB_WIDTH = 30.0 // 滑动thumb宽度
        PAD_LINE_WIDTH = 10.0 // 滑动thumb 的 高度padding
        configUIInfo()
        isPausePreview = true
        waitLoadedInitAVPlayer()
        seekBarCallBack = SeekBarCallBackImpl(onRangeSeekBarValuesChanged, onRangeSeekBarScrollChanged)
    }

    protected override func onBackPress(): Bool {
        // 释放avPlayer
        releaseAvPlayer()
        return false
    }

    protected override func aboutToDisappear(): Unit {
        // 保证页面销毁 如果还有取帧行为应该及时停止该子线程操作
        releasePixelMap()
        deleteCacheFile()
        releaseAvPlayer()
    }

    func releasePixelMap() {
        let arraylist = mListData.data_.get()
        for (i in 0..arraylist.size) {
            if (let Some(j) <- arraylist.get(i)) {
                if (let Some(k) <- j.pixelMap) {
                    AppLog.error("release i=${i}")
                    k.release()
                }
                if (let Some(k) <- j.framePlaceholder) {
                    AppLog.error("release i2=${i}")
                    k.release()
                }
            }
        }
    }

    func deleteCacheFile() {
        Directory.walk("/data/storage/el2/base/haps/entry/files", dealFile)
    }

    func dealFile(info: FileInfo): Bool {
        if (info
            .name
            .endsWith(".jpg")) {
            remove(info.path, recursive: false)
        }
        return true
    }

    func watchVideoTrimmerOption() {
        configUIInfo()
        isPausePreview = true
        waitLoadedInitAVPlayer()
    }

    @Builder
    func videoContent() {
        Stack(Alignment.Center) {
            XComponent(
                id: "xComponentId",
                `type`: XComponentType.SURFACE,
                controller: mXcomponentController
            )
                .aspectRatio(ratio)
                .onAppear(
                    {
                        =>
                        isLoaded = true
                        //                    waitLoadedInitAVPlayer()
                        onReadNext()
                        onReadNext = {=>}
                    }
                )
        }
            .width(100.percent)
            .height(70.percent)
            .onAreaChange(
                {
                    oldValue, newValue =>
                    mVideoParentWidth = newValue.width
                    mVideoParentHeight = newValue.height
                    configUIInfo()
                }
            )
    }

    @Builder
    func userSelectContent() {
        Stack() {
            Column() {
                Stack() {
                    
                }
                    .width(100.percent)
                    .height(15.percent)
                Stack() {
                    VideoThumbListView(scroller: scroller, width: mWidth, listdata: mListData)
                }
                    .width(100.percent)
                    .height(85.percent)
            }.margin(left: THUMB_WIDTH, right: THUMB_WIDTH)
            Stack() {
                RangeSeekBarView(
                    scroller: scroller,
                    mRangSeekBarOption: mRangSeekBarOption,
                    mMediaPlayerStatus: mMediaPlayerStatus,
                    thumbHandleIcon: videoThumbHandleIcon,
                    mRangSeekBarListener: seekBarCallBack.getOrThrow()
                )
            }
                .width(100.percent)
                .height(100.percent)
                .onAreaChange(
                    {
                        oldValue, newValue =>
                        mSeekBarWidth = newValue.width
                        mSeekBarHeight = newValue.height
                        configUIInfo()
                    }
                )
        }
            .width(100.percent)
            .height(50.percent)
    }

    @Builder
    func bottomClickContent() {
        Flex(FlexParams(justifyContent: FlexAlign.SpaceBetween, alignItems: ItemAlign.Center)) {
            Text("Cancel")
                .fontColor(Color.WHITE)
                .textAlign(TextAlign.Center)
                .width(80)
                //                .height(99.percent)
                .height(40)
                .onClick({
                    event =>
                    // 释放播放器并调用取消方法
                    releaseAvPlayer(isCancel: true)
                })

            Image(if (isPausePreview) {
                videoPlayIcon
            } else {
                videoPauseIcon
            })
                .width(40)
                .height(40)
                .objectFit(ImageFit.Contain)
                .onClick(
                    {
                        event =>
                        // 先改状态
                        isPausePreview = !isPausePreview
                        if (isPausePreview) {
                            mMediaPlayerStatus.isPlaying = false
                            mMediaPlayerStatus.redLineProgress = mRedProgressBarPos
                            trimmerPause()
                        } else {
                            trimmerPlay()
                        }
                    }
                )

            Text("Finish")
                .fontColor(Color(0xFF669900))
                .textAlign(TextAlign.Center)
                .width(80)
                //                .height(99.percent)
                .height(40)
                .onClick(
                    {
                        event =>
                        // TODO: 进行裁剪
                        if (isTrimming) {
                            return
                        }
                        isTrimming = true
                        videoTrimmerOption.onStartTrim()
                        // 最后一帧保护
                        var sTime1 = 0.0;
                        var eTime1 = 0.0;
                        let lastFrameTime = floor(mDuration / 1000.0) * 1000.0
                        if (endTruncationTime > lastFrameTime) {
                            eTime1 = lastFrameTime
                            sTime1 = eTime1 - (endTruncationTime - startTruncationTime)
                            eTime1 += 1000.0 // 补偿1s
                            if (sTime1 < 0.0) {
                                sTime1 = 0.0
                            }
                        } else {
                            sTime1 = startTruncationTime
                            eTime1 = endTruncationTime
                        }
                        let sTime = TimeUtils.msToHHMMSS(floor(sTime1))
                        let eTime = TimeUtils.msToHHMMSS(floor(eTime1 - sTime1))
                        let srcFilePath = videoTrimmerOption.srcFilePath
                        let sjc = DateTime
                            .now()
                            .toUnixTimeStamp()
                            .toNanoseconds()
                        let outFilePath = "/data/storage/el2/base/haps/entry/files/" + sjc.toString() + ".mp4"
                        var parser = MP4Parser()
                        let res = parser.videoClip(sTime, eTime, srcFilePath, outFilePath)
                        isTrimming = false
                        if (res == 1) {
                            AppLog.info("剪切成功 path=${outFilePath} sTime=${sTime} eTime=${eTime}")
                            videoTrimmerOption.onFinishTrim(true, outFilePath)
                        } else {
                            AppLog.error("剪切失败 path=${outFilePath} sTime=${sTime} eTime=${eTime}")
                            videoTrimmerOption.onFinishTrim(false, "")
                        }
                    }
                )
        }
            .width(100.percent)
            .height(50.percent)
    }

    @Builder
    func bottomContent() {
        Column() {
            Text(hintText)
                .fontColor(Color.WHITE)
                .height(20)
            userSelectContent()
            bottomClickContent()
        }
            .alignItems(HorizontalAlign.Center)
            .width(100.percent)
            .height(30.percent)
    }

    func build() {
        Column() {
            videoContent()
            bottomContent()
        }
            .width(100.percent)
            .height(100.percent)
            .backgroundColor(Color.BLACK)
    }

    func releaseAvPlayer(isCancel!: Bool = false): Unit {
        if (let Some(player) <- avPlayer) {
            setOffCallback()
            try {
                player.stop()
            } catch (e: BusinessException) {
                Hilog.error(0x123, "releaseAvPlayer", "[ERROR] avPlayer stop error: ${e.message}")
            }

            try {
                player.release()
            } catch (e: BusinessException) {
                Hilog.error(0x123, "releaseAvPlayer", "[ERROR] avPlayer release error: ${e.message}")
            }

            if (isCancel) {
                videoTrimmerOption.onCancel()
            }
        }
    }

    func configUIInfo(): Unit {
        if (videoTrimmerOption.VIDEO_MAX_TIME > 0.0) {
            VIDEO_MAX_TIME = videoTrimmerOption.VIDEO_MAX_TIME
        }
        if (videoTrimmerOption.VIDEO_MIN_TIME > 0.0) {
            VIDEO_MIN_TIME = videoTrimmerOption.VIDEO_MIN_TIME
        }
        if (videoTrimmerOption.MAX_COUNT_RANGE > 0.0) {
            MAX_COUNT_RANGE = videoTrimmerOption.MAX_COUNT_RANGE
        }
        if (videoTrimmerOption.THUMB_WIDTH > 0.0) {
            THUMB_WIDTH = videoTrimmerOption.THUMB_WIDTH
        }
        if (videoTrimmerOption.PAD_LINE_WIDTH > 0.0) {
            PAD_LINE_WIDTH = videoTrimmerOption.PAD_LINE_WIDTH
        }

        // 滑动条设置
        if (mVideoParentWidth > 0.0) {
            let thumbLimitHigh = mVideoParentWidth * 0.15
            let thumbLimitLow = 6.0
            if (THUMB_WIDTH > thumbLimitHigh) {
                THUMB_WIDTH = thumbLimitHigh
            }
            if (THUMB_WIDTH < thumbLimitLow) {
                THUMB_WIDTH = thumbLimitLow
            }
        }

        // 滑动条上下边框设置
        if (mVideoParentHeight > 0.0) {
            let padLimitHigh = 20.0
            let padLimitLow = 2.0
            if (PAD_LINE_WIDTH < padLimitLow) {
                PAD_LINE_WIDTH = padLimitLow
            }
            if (PAD_LINE_WIDTH > padLimitHigh) {
                PAD_LINE_WIDTH = padLimitHigh
            }
        }

        // 限制max_count_range的图片最小宽度1vp
        if (mSeekBarWidth > 0.0) {
            let maxVp = (mSeekBarWidth - 2.0 * THUMB_WIDTH)
            if (MAX_COUNT_RANGE > maxVp) {
                MAX_COUNT_RANGE = maxVp
            }

            // check 限制最大截取时间不超过 MAX_COUNT_RANGE
            if (VIDEO_MAX_TIME > MAX_COUNT_RANGE) {
                VIDEO_MAX_TIME = MAX_COUNT_RANGE
            }
        }

        Hilog.error(
            0,
            "",
            "dodo configUIInfo VIDEO_MAX_TIME=${VIDEO_MAX_TIME}  VIDEO_MIN_TIME=${VIDEO_MIN_TIME} MAX_COUNT_RANGE=${MAX_COUNT_RANGE}  THUMB_WIDTH=${THUMB_WIDTH}  PAD_LINE_WIDTH=${PAD_LINE_WIDTH}"
        )
    }

    // 设置播放时间上报监听
    func timeUpdate(): Unit {
        if (let Some(player) <- avPlayer) {
            func timeUpdataFunction(time: Int32): Unit {
                launch {
                    let currentTime: Float64 = Float64(player.currentTime)

                    if (!isPausePreview) {
                        mRedProgressBarPos = (currentTime - startTruncationTime) / (endTruncationTime -
                            startTruncationTime)
                        if (mRedProgressBarPos <= 0.0) {
                            mRedProgressBarPos = 0.0
                        }
                        if (mRedProgressBarPos > 1.0) {
                            mRedProgressBarPos = 1.0
                        }

                        mMediaPlayerStatus.isPlaying = true
                        mMediaPlayerStatus.redLineProgress = mRedProgressBarPos
                    }

                    if (currentTime >= endTruncationTime) {
                        isPausePreview = true
                        trimmerPause()
                        seekTo(Int32(startTruncationTime))
                        mMediaPlayerStatus.isPlaying = false
                        mMediaPlayerStatus.redLineProgress = 0.0
                    }
                }
            }
            player.on(AVPlayerCallbackType.TimeUpdate, DoneCallBack(timeUpdataFunction))
        }
    }

    // 设置错误监听
    func setErrorCallback(): Unit {
        if (let Some(player) <- avPlayer) {
            player.on(AVPlayerCallbackType.AVError, ErrorCallBack())
        }
    }

    // 注销回调函数接口
    func setOffCallback(): Unit {
        if (let Some(player) <- avPlayer) {
            player.off(AVPlayerCallbackType.VolumeChange)
            player.off(AVPlayerCallbackType.EndOfStream)
            player.off(AVPlayerCallbackType.SeekDone)
            player.off(AVPlayerCallbackType.DurationUpdate)
            player.off(AVPlayerCallbackType.SpeedDone)
            player.off(AVPlayerCallbackType.BitrateDone)
            player.off(AVPlayerCallbackType.BufferingUpdate)
            player.off(AVPlayerCallbackType.StartRenderFrame)
            player.off(AVPlayerCallbackType.VideoSizeChange)
            player.off(AVPlayerCallbackType.AudioInterrupt)
            player.off(AVPlayerCallbackType.AvailableBitrates)
            player.off(AVPlayerCallbackType.AVError)
            player.off(AVPlayerCallbackType.StateChange)
        }
    }

    // 设置播放surfaceID，播放音频时无需设置
    func setSurfaceID(): Unit {
        if (let Some(player) <- avPlayer) {
            player.surfaceId = surfaceID
        }
    }

    // 视频信息上报函数
    func setSourceInfo(): Unit {
        if (let Some(player) <- avPlayer) {
            // 音量变化回调函数 ----
            player.on(AVPlayerCallbackType.VolumeChange, VolumeChangeCallback())
            // 视频播放结束触发回调 ----
            player.on(AVPlayerCallbackType.EndOfStream, ArgumentNoneCallback())
            // seek操作回调函数
            player.on(AVPlayerCallbackType.SeekDone, DoneCallBack())
            // 视频总时长上报函数
            player.on(AVPlayerCallbackType.DurationUpdate, DoneCallBack())
            // 设置倍速播放回调函数
            player.on(AVPlayerCallbackType.SpeedDone, DoneCallBack())
            // bitrate设置成功回调函数
            player.on(AVPlayerCallbackType.BitrateDone, DoneCallBack())
            // 缓冲上报回调函数
            player.on(AVPlayerCallbackType.BufferingUpdate, BufferingUpdateCallback())
            // 首帧上报回调函数 ----
            player.on(AVPlayerCallbackType.StartRenderFrame, ArgumentNoneCallback())
            // 视频宽高上报回调函数 ----
            player.on(AVPlayerCallbackType.VideoSizeChange, VideoSizeChangeCallback())
            // 焦点上报回调函数 ----
            player.on(AVPlayerCallbackType.AudioInterrupt, AudioInterruptCallback())
            // HLS上报所有支持的比特率
            player.on(AVPlayerCallbackType.AvailableBitrates, AvailableBitratesCallback())
        }
    }

    // 状态机上报回调函数
    func setStateChangeCallback(): Unit {
        if (let Some(player) <- avPlayer) {
            func initializedFunc(): Unit {
                if (isNext) {
                    setSurfaceID()
                    player.prepare()
                }
            }

            func preparedFunc(): Unit {
                launch {
                    player.audioInterruptMode = InterruptMode.INDEPENDENT_MODE
                    videoPrepared()
                    if (!isPausePreview) {
                        trimmerPlay()
                    }
                    isNext = false
                }
            }

            func completedFunc(): Unit {
                launch {
                    isPausePreview = true
                    trimmerPause()
                    seekTo(Int32(startTruncationTime))
                    mRedProgressBarPos = 0.0
                    mMediaPlayerStatus.isPlaying = false
                    mMediaPlayerStatus.redLineProgress = mRedProgressBarPos
                }
            }

            let callback = StateChangeCallback()
            callback.setInitializedFunc(initializedFunc)
            callback.setPreparedFunc(preparedFunc)
            callback.setCompletedFunc(completedFunc)
            player.on(AVPlayerCallbackType.StateChange, callback)
        }
    }

    // 创建AVPlayer实例对象
    func trimmerCreateAVPlayer(): Bool {
        var ret: Bool = false
        if (let Some(player) <- avPlayer) {
            player.release()
            avPlayer = None
        }
        avPlayer = createAVPlayer()
        ret = true
        return ret
    }

    // 播放接口
    func trimmerPlay(): Unit {
        if (let Some(player) <- avPlayer) {
            try {
                player.play()
            } catch (e: Exception) {
            }
        }
    }

    // 暂停接口
    func trimmerPause(): Unit {
        if (let Some(player) <- avPlayer) {
            try {
                player.pause()
            } catch (e: Exception) {
            }
        }
    }

    // 设置速度倍数接口
    func setSpeed(speedValue: MediaPlaybackSpeed): Unit {
        if (let Some(player) <- avPlayer) {
            player.setSpeed(speedValue)
        }
    }

    // 设置视频缩放
    func setScaleType(scaleValue: VideoScaleType): Unit {
        if (let Some(player) <- avPlayer) {
            player.videoScaleType = scaleValue
        }
    }

    // 获取当前播放时间
    func getCurrentTime(): Int32 {
        if (let Some(player) <- avPlayer) {
            return player.currentTime
        }
        return 0
    }

    // 获取当前播放状态函数
    func getPlayerState(): AVPlayerState {
        if (let Some(player) <- avPlayer) {
            return player.state
        }
        return AVPlayerState.AVError
    }

    // 设置loop
    func setLoop(loopValue: Bool): Unit {
        if (let Some(player) <- avPlayer) {
            player.loop = loopValue
        }
    }

    func runNextFunction(nextFunction: () -> Unit): Unit {
        if (!isLoaded) {
            onReadNext = nextFunction
        } else {
            nextFunction()
        }
    }

    func waitLoadedInitAVPlayer(): Unit {
        runNextFunction(initAVPlayer)
    }

    // 初始化播放器
    func initAVPlayer(): Unit {
        try {
            let filePath: String = videoTrimmerOption.srcFilePath
            fd = FileFs
                .open(filePath, mode: OpenMode
                    .READ_ONLY
                    .mode)
                .fd
            fdPath = "${fdHead}${fd}"

            surfaceID = mXcomponentController.getXComponentSurfaceId()
            trimmerCreateAVPlayer()
            setStateChangeCallback()
            setErrorCallback()
            timeUpdate()
            setSourceInfo()
            if (let Some(player) <- avPlayer) {
                player.url = fdPath
            }
        } catch (e: BusinessException) {
            Hilog.error(0, "initAVPlayer", "initAVPlayer error : ${e.message}")
        }
    }

    func videoPrepared(): Unit {
        if (let Some(player) <- avPlayer) {
            hintText = "拖动选择要剪辑的${VIDEO_MAX_TIME}s以内片段"
            ratio = Float64(player.width) / Float64(player.height)
            mDuration = Float64(player.duration)
            startTruncationTime = 0.0
            endTruncationTime = min(VIDEO_MAX_TIME * 1000.0, mDuration)

            if (!getRestoreState()) {
                seekTo(Int32(mRedProgressBarPos))
            } else {
                setRestoreState(false)
                seekTo(Int32(mRedProgressBarPos))
            }

            initList()
            initRangeSeekBarView()
        }
    }

    func initList(): Unit {
        for (i in 0..Int64(mDuration) : 1000) {
            var tmp = ThumbContent(framePlaceholder: Option<PixelMap>.None, frameBackground: Color.BLACK,
                pixelMap: Option<PixelMap>.None)
            tmp.frameBackground = videoTrimmerOption.frameBackground
            tmp.framePlaceholder = videoTrimmerOption.framePlaceholder
            mListData.pushData(tmp)
        }
        var firstLoadMax = MAX_COUNT_RANGE
        var mDurationTmp = mDuration / 1000.0
        if (mDurationTmp < MAX_COUNT_RANGE) {
            firstLoadMax = ceil(mDurationTmp)
        }
        // 从MP4Parser库中获取关键帧，存放到对应的ThumbContent中
        var parser = MP4Parser()
        videoTrimmerOption.onStartLoad()
        updateList()
        for (count in 0..Int64(firstLoadMax)) {
            videoThumbWidth = Int32(((mSeekBarWidth - 2.0 * THUMB_WIDTH) / firstLoadMax) * px2vpValue)
            videoThumbHeight = Int32(mSeekBarHeight * px2vpValue)
            let sjc = DateTime
                .now()
                .toUnixTimeStamp()
                .toNanoseconds()
            let outFilePathjpg = "/data/storage/el2/base/haps/entry/files/" + sjc.toString() + "_" + count.toString() + ".jpg"
            let executionResult = parser.getFrameAtTime(TimeUtils.msToHHMMSS(Float64(count * 1000)),
                FrameOption.OPTION_CLOSEST, videoTrimmerOption.srcFilePath, outFilePathjpg)
            if (executionResult == 1) {
                var data: Array<UInt8> = File1.readFrom(outFilePathjpg)
                let imageSource = createImageSource(data)
                let regionSize: Size = Size(width: videoThumbWidth, height: videoThumbHeight)
                let desiredRegion: Region = Region(regionSize, 0, 0)
                let desiredSize: Size = Size(width: videoThumbWidth, height: videoThumbHeight)
                let decodingOptions = DecodingOptions(
                    sampleSize: 1,
                    rotate: 0,
                    editable: true,
                    desiredSize: desiredSize,
                    desiredRegion: desiredRegion,
                    desiredPixelFormat: PixelMapFormat.RGBA_8888,
                    index: 0
                )
                let pixmap = imageSource.createPixelMap(options: decodingOptions)
                imageSource.release()
                updateList2(count, pixmap)
                if (count == Int64(firstLoadMax) - 1) {
                    videoTrimmerOption.onFinishLoad()
                }
            } else {
                AppLog.error("MP4Parser Clip Failed")
            }
        }
    }

    func updateList(): Unit {
        launch {
            mWidth = (mSeekBarWidth - THUMB_WIDTH * 2.0) / MAX_COUNT_RANGE
        }
    }

    func updateList2(count: Int64, pixelMap: PixelMap): Unit {
        launch {
            mListData.data_[count].pixelMap = pixelMap
            mListData.notifyDataChange(count)
            mWidth = (mSeekBarWidth - THUMB_WIDTH * 2.0) / MAX_COUNT_RANGE
        }
    }

    func initRangeSeekBarView(): Unit {
        var tmpOption: RangSeekBarOption = RangSeekBarOption()
        tmpOption.mLeftProgressPos = 0.0
        tmpOption.mRightProgressPos = mDuration
        tmpOption.mMinShootTime = VIDEO_MIN_TIME
        tmpOption.mMaxShootTime = VIDEO_MAX_TIME
        tmpOption.mMaxCountRange = MAX_COUNT_RANGE
        tmpOption.mThumbWidth = THUMB_WIDTH
        tmpOption.mPaddingTopBottom = PAD_LINE_WIDTH
        mRangSeekBarOption = tmpOption
    }

    func setRestoreState(fromRestore: Bool): Unit {
        isFromRestore = fromRestore
    }

    func getRestoreState(): Bool {
        return isFromRestore
    }

    func seekTo(timeMs: Int32): Unit {
        if (let Some(player) <- avPlayer) {
            player.seek(timeMs)
        }
    }

    public func onRangeSeekBarValuesChanged(minValue: Float64, maxValue: Float64): Unit {
        trimmerPause()
        isPausePreview = true
        startTruncationTime = floor(minValue)
        endTruncationTime = floor(maxValue)
        mMediaPlayerStatus.isPlaying = false
        mMediaPlayerStatus.redLineProgress = 0.0
        seekTo(Int32(startTruncationTime))
    }

    public func onRangeSeekBarScrollChanged(startPos: Float64, endPos: Float64): Unit {
        spawn {
            if (mListData.data_.size == 0) {
                for (i in 0..Int64(mDuration) : 1000) {
                    let temp = ThumbContent(framePlaceholder: Option<PixelMap>.None, frameBackground: Color.BLACK,
                        pixelMap: Option<PixelMap>.None)
                    temp.framePlaceholder = videoTrimmerOption.framePlaceholder
                    temp.frameBackground = videoTrimmerOption.frameBackground
                    mListData.pushData(temp)
                }
            }

            var reqStartPos = 0
            var startPosTime = Int64(startPos)
            var endPosTime = Int64(endPos)
            for (i in startPosTime..(endPosTime + 1)) {
                if (i < mListData.data_.size && mListData.data_[i]
                    .pixelMap
                    .isNone()) {
                    reqStartPos = i
                    break
                } else {
                    continue
                }
            }
            if (reqStartPos > 0) {
                let reqCount = endPosTime - reqStartPos + 1
                let count = 0
                var parser = MP4Parser()
                videoTrimmerOption.onStartLoad()
                for (count in 0..Int64(reqCount)) {
                    let sjc = DateTime
                        .now()
                        .toUnixTimeStamp()
                        .toNanoseconds()
                    let outFilePathjpg = "/data/storage/el2/base/haps/entry/files/" + sjc.toString() + "_" + count.toString() + ".jpg"
                    let executionResult = parser.getFrameAtTime(
                        TimeUtils.msToHHMMSS(Float64((reqStartPos + count) * 1000)), FrameOption.OPTION_CLOSEST,
                        videoTrimmerOption.srcFilePath, outFilePathjpg)
                    if (executionResult == 1) {
                        var data: Array<UInt8> = File1.readFrom(outFilePathjpg)
                        let imageSource = createImageSource(data)
                        let regionSize: Size = Size(width: videoThumbWidth, height: videoThumbHeight)
                        let desiredRegion: Region = Region(regionSize, 0, 0)
                        let desiredSize: Size = Size(width: videoThumbWidth, height: videoThumbHeight)
                        let decodingOptions = DecodingOptions(
                            sampleSize: 1,
                            rotate: 0,
                            editable: true,
                            desiredSize: desiredSize,
                            desiredRegion: desiredRegion,
                            desiredPixelFormat: PixelMapFormat.RGBA_8888,
                            index: 0
                        )
                        let pixmap = imageSource.createPixelMap(options: decodingOptions)
                        imageSource.release()
                        updateList2(reqStartPos + count, pixmap)
                        if (count == Int64(reqCount) - 1) {
                            videoTrimmerOption.onFinishLoad()
                        }
                    } else {
                        AppLog.error("MP4Parser Clip Failed")
                    }
                }
            }
        }
    }
}

// AVPlayerCallbackType.BitrateDone
// AVPlayerCallbackType.SeekDone
// AVPlayerCallbackType.SpeedDone
// AVPlayerCallbackType.TimeUpdate
// AVPlayerCallbackType.DurationUpdate
class DoneCallBack <: Callback1Argument<Int32> {
    var timeFunc: (timePos: Int32) -> Unit = {timePos =>}

    public init() {}
    public init(callBack: (timePos: Int32) -> Unit) {
        timeFunc = callBack
    }

    public override func invoke(timePos: Int32): Unit {
        timeFunc(timePos)
    }
}

// AVPlayerCallbackType.AVError
class ErrorCallBack <: Callback1Argument<BusinessException> {
    public init() {}
    public override func invoke(e: BusinessException): Unit {
        Hilog.error(0, "ErrorCallBack", "ErrorCallBack: ${e.message}")
    }
}

// AVPlayerCallbackType.StateChange
class StateChangeCallback <: OnAVPlayerStateChangeHandle {
    var initializedFunc: () -> Unit = {=>}
    var preparedFunc: () -> Unit = {=>}
    var completedFunc: () -> Unit = {=>}

    public init() {}

    public func setInitializedFunc(method: () -> Unit): Unit {
        initializedFunc = method
    }

    public func setPreparedFunc(method: () -> Unit): Unit {
        preparedFunc = method
    }

    public func setCompletedFunc(method: () -> Unit): Unit {
        completedFunc = method
    }

    public override func invoke(state: AVPlayerState, reason: StateChangeReason): Unit {
        match (state) {
            case AVPlayerState.Idle => ()
            case AVPlayerState.Initialized => initializedFunc()
            case AVPlayerState.Prepared => preparedFunc()
            case AVPlayerState.Playing => ()
            case AVPlayerState.Paused => ()
            case AVPlayerState.Completed => completedFunc()
            case AVPlayerState.Stopped => ()
            case AVPlayerState.Released => ()
            case AVPlayerState.AVError => ()
            case _ => ()
        }
    }
}

// AVPlayerCallbackType.AvailableBitrates
class AvailableBitratesCallback <: Callback1Argument<Array<Int32>> {
    public init() {}
    public override func invoke(e: Array<Int32>): Unit {
        for (i in e) {
            Hilog.error(0, "AvailableBitratesCb", "AvailableBitratesCb: ${i}")
        }
    }
}

// AVPlayerCallbackType.VolumeChange
class VolumeChangeCallback <: Callback1Argument<Float32> {
    public init() {}
    public override func invoke(volume: Float32): Unit {
        Hilog.error(0, "VolumeChangeCallback", "VolumeChangeCallback: current volume = ${volume}")
    }
}

// AVPlayerCallbackType.EndOfStream
// AVPlayerCallbackType.StartRenderFrame
class ArgumentNoneCallback <: Callback0Argument {
    public init() {}
    public override func invoke(): Unit {
        Hilog.error(0, "ArgumentNoneCallback", "ArgumentNoneCallback")
    }
}

// AVPlayerCallbackType.BufferingUpdate
class BufferingUpdateCallback <: OnBufferingUpdateHandler {
    public init() {}
    public override func invoke(infoType: BufferingInfoType, value: Int32): Unit {
        Hilog.error(0, "BufferingUpdateCallback", "BufferingUpdateCallback: (infoType: ${infoType}, value: ${value})")
    }
}

// AVPlayerCallbackType.VideoSizeChange
class VideoSizeChangeCallback <: OnVideoSizeChangeHandler {
    public init() {}
    public override func invoke(width: Int32, height: Int32): Unit {
        Hilog.error(0, "VideoSizeChangeCallback", "VideoSizeChangeCallback: (width: ${width}, height: ${height})")
    }
}

// AVPlayerCallbackType.AudioInterrupt
class AudioInterruptCallback <: Callback1Argument<InterruptEvent> {
    public init() {}
    public override func invoke(info: InterruptEvent): Unit {
        Hilog.error(0, "AudioInterruptCallback", "AudioInterruptCallback")
    }
}
