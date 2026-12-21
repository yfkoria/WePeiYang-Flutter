import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'package:we_pei_yang_flutter/auth/auth_router.dart';
import 'package:we_pei_yang_flutter/commons/preferences/common_prefs.dart';
import 'package:we_pei_yang_flutter/commons/themes/template/wpy_theme_data.dart';
import 'package:we_pei_yang_flutter/commons/util/text_util.dart';
import 'package:we_pei_yang_flutter/gpa/view/classes_need_vpn_dialog.dart';
import 'package:we_pei_yang_flutter/schedule/model/exam.dart';
import 'package:we_pei_yang_flutter/schedule/model/exam_provider.dart';

import '../../commons/themes/wpy_theme.dart';
import '../../commons/widgets/w_button.dart';
import '../view/custom_exam_sheet.dart';

class ExamPage extends StatefulWidget {
  @override
  _ExamPageState createState() => _ExamPageState();
}

class _ExamPageState extends State<ExamPage> {
  get _color => WpyTheme.of(context).get(WpyColorKey.oldThirdActionColor);

  Future<void> _refresh() async {
    if (ModalRoute.of(context)?.isCurrent != true) return;
    if (CommonPreferences.firstClassesDialog.value) {
      CommonPreferences.firstClassesDialog.value = false;
      await showDialog<void>(
        context: context,
        builder: (_) => ClassesNeedVPNDialog(),
      );
      if (!mounted) return;
    }
    if (!CommonPreferences.isBindTju.value) {
      Navigator.pushNamed(context, AuthRouter.tjuBind);
      return;
    }
    context.read<ExamProvider>().refreshExamByBackend(context);
  }

  @override
  Widget build(BuildContext context) {
    var appBar = AppBar(
      backgroundColor:
          WpyTheme.of(context).get(WpyColorKey.primaryBackgroundColor),
      elevation: 0,
      leading: WButton(
          child: Icon(Icons.arrow_back, color: _color, size: 32.r),
          onPressed: () => Navigator.pop(context)),
      actions: [
        IconButton(
          tooltip: '添加考试',
          icon: Icon(Icons.add, color: _color, size: 28.r),
          onPressed: () => showCustomExamSheet(context),
        ),
        IconButton(
          icon: Icon(Icons.autorenew, color: _color, size: 28.r),
          onPressed: _refresh,
        ),
        SizedBox(width: 10.w),
      ],
      systemOverlayStyle: WpyTheme.of(context).isDarkTheme
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
    );

    return Scaffold(
      appBar: appBar,
      backgroundColor:
          WpyTheme.of(context).get(WpyColorKey.secondaryBackgroundColor),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 10.w),
        child: Consumer<ExamProvider>(
          builder: (context, provider, _) {
            List<Widget> unfinished = provider.unfinished.isEmpty
                ? [
                    Center(
                        child: Text('没有未完成的考试哦',
                            style:
                                TextUtil.base.w300.unlabeled(context).sp(12)))
                  ]
                : provider.unfinished
                    .map((e) => examCard(context, e, false))
                    .toList();
            List<Widget> finished = provider.finished.isEmpty
                ? [
                    Center(
                        child: Text('没有已完成的考试哦',
                            style:
                                TextUtil.base.w300.unlabeled(context).sp(12)))
                  ]
                : provider.finished
                    .map((e) => examCard(context, e, true))
                    .toList();
            return ListView(
              children: [
                SizedBox(height: 10.h),
                Text('未完成',
                    style: TextUtil.base.bold.sp(16).customColor(_color)),
                SizedBox(height: 5.h),
                ...unfinished,
                SizedBox(height: 15.h),
                Text('已完成',
                    style: TextUtil.base.bold.sp(16).customColor(_color)),
                SizedBox(height: 5.h),
                ...finished,
              ],
            );
          },
        ),
      ),
    );
  }

  List<Color> get _scheduleColor => [
        WpyTheme.of(context).get(WpyColorKey.examAColor), // #727588
        WpyTheme.of(context).get(WpyColorKey.examBColor), // #8F92A5
        WpyTheme.of(context).get(WpyColorKey.examCColor), // #7A778A
        WpyTheme.of(context).get(WpyColorKey.examDColor), // #8E7A96
        WpyTheme.of(context).get(WpyColorKey.examEColor), // #8286A1
      ];

  Widget examCard(BuildContext context, Exam exam, bool finished) {
    int code = exam.name.hashCode + DateTime.now().day;

    var unfinishedColor = _scheduleColor[code % _scheduleColor.length];
    final target = exam.scheduledDate;
    String remain = '';
    if (!finished && target == null) {
      remain = 'Unknown';
    } else if (!finished && target != null) {
      final diff = target.difference(DateUtils.dateOnly(DateTime.now())).inDays;
      remain = diff == 0 ? 'Today' : '${diff}day${diff == 1 ? '' : 's'}';
    }
    final foreground = finished
        ? WpyTheme.of(context).get(WpyColorKey.infoTextColor)
        : Colors.white;
    final cardText = TextUtil.base.customColor(foreground);
    final custom = context.read<ExamProvider>().isCustom(exam);
    return Padding(
      padding: EdgeInsets.fromLTRB(0, 4.h, 14.w, 4.h),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10.r),
        child: Container(
          decoration: BoxDecoration(
            color: finished
                ? WpyTheme.of(context).get(WpyColorKey.reverseTextColor)
                : unfinishedColor,
          ),
          child: InkWell(
            onTap:
                custom ? () => showCustomExamSheet(context, exam: exam) : null,
            borderRadius: BorderRadius.circular(10.r),
            splashFactory: InkRipple.splashFactory,
            child: Stack(
              children: [
                if (remain.isNotEmpty)
                  Positioned.fill(
                    child: FractionallySizedBox(
                      alignment: Alignment.bottomRight,
                      widthFactor: 0.5,
                      child: FittedBox(
                        alignment: Alignment.bottomRight,
                        fit: BoxFit.scaleDown,
                        child: Text(remain,
                            style: TextUtil.base.Fourche.bold.italic
                                .customColor(foreground.withValues(alpha: 0.12))
                                .sp(55)),
                      ),
                    ),
                  ),
                DefaultTextStyle(
                  style: TextStyle(color: foreground),
                  child: Padding(
                    padding:
                        EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(exam.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: cardText.sp(20)),
                        SizedBox(height: 10.h),
                        Row(
                          children: [
                            if (custom) ...[
                              Icon(Icons.edit_outlined,
                                  size: 17.r, color: foreground),
                              SizedBox(width: 8.w),
                            ],
                            Expanded(
                              child: Text(exam.arrange,
                                  textAlign: TextAlign.end,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: cardText.w500.sp(18)),
                            ),
                          ],
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Icon(Icons.location_on_outlined,
                                size: 17.r, color: foreground),
                            SizedBox(width: 3.w),
                            Expanded(
                              child: Text(exam.place,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: cardText.w300.sp(14)),
                            ),
                            SizedBox(width: 8.w),
                            Text(target == null ? '时间未安排' : exam.date,
                                style: cardText.w500.sp(14)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
