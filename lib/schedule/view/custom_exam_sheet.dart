import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../commons/themes/template/wpy_theme_data.dart';
import '../../commons/themes/wpy_theme.dart';
import '../../commons/util/text_util.dart';
import '../../commons/widgets/w_button.dart';
import '../model/exam.dart';
import '../model/exam_provider.dart';
import '../model/schedule_day_rules.dart';

Future<void> showCustomExamSheet(BuildContext context, {Exam? exam}) {
  final provider = context.read<ExamProvider>();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor:
        WpyTheme.of(context).get(WpyColorKey.secondaryBackgroundColor),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
    ),
    builder: (_) => _CustomExamSheet(provider: provider, exam: exam),
  );
}

class _CustomExamSheet extends StatefulWidget {
  final ExamProvider provider;
  final Exam? exam;

  const _CustomExamSheet({required this.provider, this.exam});

  @override
  State<_CustomExamSheet> createState() => _CustomExamSheetState();
}

class _CustomExamSheetState extends State<_CustomExamSheet> {
  late String _name = widget.exam?.name ?? '';
  late String _location = widget.exam?.location ?? '';
  late String _seat = widget.exam?.seat ?? '';
  DateTime? _date = DateTime.now();
  TimeOfDay? _start = const TimeOfDay(hour: 8, minute: 30);
  TimeOfDay? _end = const TimeOfDay(hour: 10, minute: 30);
  bool _showNameError = false;
  bool _busy = false;
  bool _saveFailed = false;

  @override
  void initState() {
    super.initState();
    final exam = widget.exam;
    if (exam == null) return;
    _date = exam.scheduledDate;
    final times = exam.arrange.split('-');
    _start = times.length == 2 ? _parseTime(times.first) : null;
    _end = times.length == 2 ? _parseTime(times.last) : null;
  }

  TimeOfDay? _parseTime(String value) {
    final match =
        RegExp(r'^([01]?\d|2[0-3]):([0-5]\d)$').firstMatch(value.trim());
    if (match == null) return null;
    return TimeOfDay(hour: int.parse(match[1]!), minute: int.parse(match[2]!));
  }

  String _timeText(TimeOfDay? time) => time == null
      ? '请选择'
      : '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  // 相对亮度约为 0.179 时，黑字和白字的对比度相同。
  Color _onAction(Color background) =>
      background.computeLuminance() > 0.179 ? Colors.black : Colors.white;

  Widget _pickerTheme(BuildContext context, Widget? child) {
    final theme = WpyTheme.of(context);
    final action = theme.get(WpyColorKey.primaryActionColor);
    final scheme = ColorScheme.fromSeed(
      seedColor: action,
      brightness: theme.brightness,
      surface: theme.get(WpyColorKey.primaryBackgroundColor),
    );
    return Localizations.override(
      context: context,
      locale: const Locale('zh', 'CN'),
      delegates: GlobalMaterialLocalizations.delegates,
      child: Theme(
        data: Theme.of(context).copyWith(
          colorScheme:
              scheme.copyWith(primary: action, onPrimary: _onAction(action)),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(foregroundColor: scheme.primary),
          ),
        ),
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final date = await showDatePicker(
      context: context,
      cancelText: '取消',
      confirmText: '确定',
      builder: _pickerTheme,
      helpText: '考试日期',
      initialDate: _date,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100, 12, 31),
    );
    if (date != null && mounted) setState(() => _date = date);
  }

  Future<void> _pickTime({required bool start}) async {
    FocusScope.of(context).unfocus();
    final time = await showTimePicker(
      context: context,
      helpText: start ? '开始时间' : '结束时间',
      initialTime: (start ? _start : _end) ?? TimeOfDay.now(),
      cancelText: '取消',
      confirmText: '确定',
      hourLabelText: '时',
      minuteLabelText: '分',
      builder: _pickerTheme,
    );
    if (time == null || !mounted) return;
    setState(() {
      if (start) {
        _start = time;
      } else {
        _end = time;
      }
    });
  }

  String? get _scheduleError {
    if (_date == null && (_start == null || _end == null)) {
      return '请重新选择考试日期和时间';
    }
    if (_date == null) return '请重新选择考试日期';
    if (_start == null || _end == null) return '请重新选择考试时间';
    if (!_start!.isBefore(_end!)) return '结束时间需晚于开始时间';
    return null;
  }

  void _save() {
    if (_busy || ModalRoute.of(context)?.isCurrent != true) return;
    if (_name.trim().isEmpty) {
      setState(() => _showNameError = true);
      return;
    }
    if (_scheduleError != null) return;
    _busy = true;
    final saved = widget.provider.saveCustomExam(Exam(
      widget.exam?.id ?? const Uuid().v4(),
      _name.trim(),
      '自定义',
      scheduleDateKey(_date!),
      '${_timeText(_start)}-${_timeText(_end)}',
      _location.trim(),
      _seat.trim(),
      '',
      '',
    ));
    if (!saved) {
      _busy = false;
      setState(() => _saveFailed = true);
      return;
    }
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    if (_busy || ModalRoute.of(context)?.isCurrent != true) return;
    _busy = true;
    void closeDialog(BuildContext dialogContext, bool confirmed) {
      if (ModalRoute.of(dialogContext)?.isCurrent == true) {
        Navigator.pop(dialogContext, confirmed);
      }
    }

    final theme = WpyTheme.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.get(WpyColorKey.primaryBackgroundColor),
        title: Text('删除这场考试？', style: TextUtil.base.bold.label(context).sp(18)),
        content: Text(widget.exam!.name,
            style: TextUtil.base.secondary(context).sp(14)),
        actions: [
          TextButton(
              onPressed: () => closeDialog(context, false),
              child: Text('取消', style: TextUtil.base.secondary(context))),
          TextButton(
            onPressed: () => closeDialog(context, true),
            child: Text('删除',
                style: TextUtil.base
                    .customColor(theme.get(WpyColorKey.errorActionColor))),
          ),
        ],
      ),
    );
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    if (confirmed != true) {
      _busy = false;
      return;
    }
    widget.provider.deleteCustomExam(widget.exam!);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = WpyTheme.of(context);
    final action = theme.get(WpyColorKey.primaryActionColor);
    final textStyle = TextUtil.base.PingFangSC.label(context).sp(14);
    final error = !widget.provider.canEditCustomExams
        ? '账号信息已变更或缺失，请重新登录后再试'
        : _scheduleError;
    Widget errorText(String message) => Padding(
          padding: EdgeInsets.only(left: 14.w, top: 4.h),
          child: Text(message,
              style: TextUtil.base
                  .sp(12)
                  .customColor(theme.get(WpyColorKey.errorActionColor))),
        );

    final field = InputDecoration(
      filled: true,
      fillColor: theme.get(WpyColorKey.primaryBackgroundColor),
      border: OutlineInputBorder(
        borderSide: BorderSide.none,
        borderRadius: BorderRadius.circular(12.r),
      ),
      contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
      hintStyle: TextUtil.base.secondary(context).sp(14),
      prefixIconColor: action,
    );

    Widget picker(String label, String value, VoidCallback onTap) {
      return WButton(
        onPressed: onTap,
        child: ListTile(
          tileColor: field.fillColor,
          shape: field.border,
          dense: true,
          title: Text(label, style: TextUtil.base.secondary(context).sp(12)),
          subtitle: Text(value, style: textStyle.medium),
          trailing: Icon(Icons.expand_more, size: 18.r, color: action),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            20.w, 0, 20.w, 20.h + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Expanded(
                  child: Text(widget.exam == null ? '添加自定义考试' : '编辑自定义考试',
                      style: textStyle.bold.sp(18))),
              if (widget.exam != null)
                IconButton(
                  tooltip: '删除考试',
                  onPressed: _delete,
                  icon: Icon(Icons.delete_outline,
                      color: theme.get(WpyColorKey.errorActionColor)),
                ),
            ]),
            SizedBox(height: 6.h),
            Text('仅保存在本机，刷新考表会保留，退出登录会清除',
                style: TextUtil.base.secondary(context).sp(12)),
            SizedBox(height: 16.h),
            TextFormField(
              initialValue: _name,
              onChanged: (value) {
                _name = value;
                if (_showNameError) setState(() => _showNameError = false);
              },
              style: textStyle,
              decoration: field.copyWith(
                prefixIcon: const Icon(Icons.edit_outlined),
                hintText: '考试名称',
              ),
            ),
            if (_showNameError) errorText('请填写考试名称'),
            SizedBox(height: 10.h),
            picker('考试日期', _date == null ? '请选择' : scheduleDateKey(_date!),
                _pickDate),
            SizedBox(height: 10.h),
            Row(spacing: 10.w, children: [
              Expanded(
                  child: picker(
                      '开始时间', _timeText(_start), () => _pickTime(start: true))),
              Expanded(
                  child: picker(
                      '结束时间', _timeText(_end), () => _pickTime(start: false))),
            ]),
            if (error != null) errorText(error),
            SizedBox(height: 10.h),
            Row(spacing: 10.w, children: [
              Expanded(
                  flex: 3,
                  child: TextFormField(
                    initialValue: _location,
                    onChanged: (value) => _location = value,
                    style: textStyle,
                    textInputAction: TextInputAction.next,
                    decoration: field.copyWith(
                        hintText: '地点（选填）',
                        prefixIcon: const Icon(Icons.location_on_outlined)),
                  )),
              Expanded(
                flex: 2,
                child: TextFormField(
                  initialValue: _seat,
                  onChanged: (value) => _seat = value,
                  style: textStyle,
                  decoration: field.copyWith(hintText: '座位（选填）'),
                ),
              ),
            ]),
            SizedBox(height: 18.h),
            if (_saveFailed) errorText('保存失败，请重试'),
            FilledButton(
              onPressed: error == null ? _save : null,
              style: FilledButton.styleFrom(
                backgroundColor: action,
                foregroundColor: _onAction(action),
                padding: EdgeInsets.symmetric(vertical: 13.h),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r)),
              ),
              child: Text('保存',
                  style:
                      TextStyle(fontSize: 15.sp, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}
