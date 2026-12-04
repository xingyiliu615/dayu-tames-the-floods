// F4：按 id 差分的插入/移除动画列表（设备增删）。
//
// 用官方 [AnimatedList]：插入项尺寸 + 透明度展开，移除项收缩后消失；顺序与内容
// 变化（改名、切换默认设备）就地更新，不重播动画。设备列表通常只有几项，因此
// 用 `shrinkWrap` + 禁用自身滚动嵌在页面的 `ListView` 里。
import 'package:material_ui/material_ui.dart';

class AnimatedItemList<T> extends StatefulWidget {
  const AnimatedItemList({
    super.key,
    required this.items,
    required this.idOf,
    required this.itemBuilder,
    this.spacing = 0,
  });

  final List<T> items;
  final Object Function(T item) idOf;

  /// 构建单项；[animation] 为该项的插入/移除进度。
  final Widget Function(
    BuildContext context,
    T item,
    Animation<double> animation,
  )
  itemBuilder;

  /// 项与项之间的固定间距（移除时随该项一起收起）。
  final double spacing;

  @override
  State<AnimatedItemList<T>> createState() => _AnimatedItemListState<T>();
}

class _AnimatedItemListState<T> extends State<AnimatedItemList<T>> {
  final GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();
  late List<T> _items;

  /// 实际插入/移除时长：系统「移除动画」时为 0。
  Duration _duration = Durations.medium2;

  @override
  void initState() {
    super.initState();
    _items = List<T>.of(widget.items);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Durations.medium2;
  }

  @override
  void didUpdateWidget(AnimatedItemList<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final targetIds = widget.items.map(widget.idOf).toList(growable: false);

    // 先移除（从后往前，避免下标失效），再插入。
    for (var i = _items.length - 1; i >= 0; i--) {
      if (!targetIds.contains(widget.idOf(_items[i]))) {
        final removed = _items.removeAt(i);
        _listKey.currentState?.removeItem(
          i,
          (context, animation) => _buildItem(context, removed, animation),
          duration: _duration,
        );
      }
    }
    for (var i = 0; i < widget.items.length; i++) {
      final item = widget.items[i];
      final id = widget.idOf(item);
      if (!_items.any((existing) => widget.idOf(existing) == id)) {
        _items.insert(i, item);
        _listKey.currentState?.insertItem(i, duration: _duration);
      }
    }
    // 就地更新（改名 / 默认设备变化），不重播动画。
    for (var i = 0; i < _items.length && i < widget.items.length; i++) {
      _items[i] = widget.items[i];
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedList(
      key: _listKey,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      initialItemCount: _items.length,
      itemBuilder: (context, index, animation) {
        if (index < 0 || index >= _items.length) {
          return const SizedBox.shrink();
        }
        return _buildItem(context, _items[index], animation);
      },
    );
  }

  Widget _buildItem(BuildContext context, T item, Animation<double> animation) {
    return SizeTransition(
      sizeFactor: animation.drive(
        CurveTween(curve: Easing.emphasizedDecelerate),
      ),
      axis: Axis.vertical,
      alignment: Alignment.topCenter,
      child: FadeTransition(
        opacity: animation,
        child: Padding(
          padding: EdgeInsets.only(bottom: widget.spacing),
          child: widget.itemBuilder(context, item, animation),
        ),
      ),
    );
  }
}
