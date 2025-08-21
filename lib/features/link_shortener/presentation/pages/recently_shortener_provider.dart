import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/service_locator.dart' as di;
import '../../../../l10n/l10n.dart';
import '../../domain/usecases/create_alias.dart';
import '../../domain/usecases/get_history.dart';
import '../bloc/link_shortener_bloc.dart';
import 'recently_shortener_page.dart';

class RecentlyShortenerProvider extends StatelessWidget {
  const RecentlyShortenerProvider({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => LinkShortenerBloc(
        createAlias: di.sl<CreateAlias>(),
        getHistory: di.sl<GetHistory>(),
        l10n: AppLocalizations.of(context),
      )..add(GetHistoryEvent()),
      child: const RecentlyShortenerPage(),
    );
  }
}
