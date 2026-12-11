import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case system, en, ja, zh
    var id: String { rawValue }

    static let storageKey = "appLanguage"

    static var current: AppLanguage {
        AppLanguage(rawValue: UserDefaults.standard.string(forKey: storageKey) ?? "") ?? .system
    }

    /// Language actually used for lookups.
    var resolved: AppLanguage {
        guard self == .system else { return self }
        let pref = Locale.preferredLanguages.first ?? "en"
        if pref.hasPrefix("ja") { return .ja }
        if pref.hasPrefix("zh") { return .zh }
        return .en
    }

    var locale: Locale {
        switch self {
        case .system: .autoupdatingCurrent
        case .en: Locale(identifier: "en")
        case .ja: Locale(identifier: "ja")
        case .zh: Locale(identifier: "zh-Hans")
        }
    }

    var displayName: String {
        switch self {
        case .system: tr("System")
        case .en: "English"
        case .ja: "日本語"
        case .zh: "简体中文"
        }
    }
}

/// Translate an English UI string into the selected app language.
func tr(_ en: String) -> String {
    switch AppLanguage.current.resolved {
    case .ja: Translations.ja[en] ?? en
    case .zh: Translations.zh[en] ?? en
    default: en
    }
}

private enum Translations {
    static let ja: [String: String] = [
        "%.0f%% faster": "%.0f%%速い",
        "%.0f%% slower": "%.0f%%遅い",
        "Summary": "概要",
        "Distance": "距離",
        "Last 8 weeks": "過去8週間",
        "Highlights": "ハイライト",
        "Pace": "ペース",
        "Swims": "スイム",
        "No swims yet": "スイム記録なし",
        "Start a swim with SwimHR on Apple Watch. It will appear here.": "Apple WatchのSwimHRで泳ぐと、ここに表示されます。",
        "This Week": "今週",
        "Time": "時間",
        "Pool Swim": "プールスイム",
        "Open Water Swim": "オープンウォータースイム",
        "Settings": "設定",
        "Privacy Policy": "プライバシーポリシー",
        "SwimHR is not a medical device. Heart rate zones and training metrics are estimates for fitness use only.": "SwimHRは医療機器ではありません。心拍ゾーンとトレーニング指標はフィットネス用の推定値です。",
        "Couldn't complete the action": "操作を完了できませんでした",
        "Delete": "削除",
        "Cancel": "キャンセル",
        "Delete this swim from Health?": "この水泳記録をヘルスケアから削除しますか？",
        "Only swims recorded by SwimHR can be deleted.": "SwimHRで記録した水泳のみ削除できます。",
        "Done": "完了",
        "Language": "言語",
        "System": "システム",
        "Heart Rate": "心拍数",
        "Used for heart rate zones. A common estimate is 220 minus your age.": "心拍ゾーンの計算に使います。一般的な目安は220から年齢を引いた値です。",
        "%d swims": "%d回",
        "Max heart rate: %d bpm": "最大心拍数: %d bpm",
        "Your average pace over the last 30 days is steady at %@/100m.": "過去30日間の平均ペースは%@/100mで安定しています。",
        "Your average pace over the last 30 days is %d s/100m faster than the 30 days before.": "過去30日間の平均ペースは、その前の30日間より100mあたり%d秒速くなっています。",
        "Your average pace over the last 30 days is %d s/100m slower than the 30 days before.": "過去30日間の平均ペースは、その前の30日間より100mあたり%d秒遅くなっています。",
        "Workout Details": "ワークアウトの詳細",
        "Workout Time": "ワークアウト時間",
        "Avg. Pace": "平均ペース",
        "Strokes": "ストローク",
        "Avg. SWOLF": "平均SWOLF",
        "Laps": "ラップ",
        "Lap": "ラップ",
        "Avg %d BPM": "平均 %d BPM",
        "Dot shows average heart rate within the session range.": "点はセッション範囲内の平均心拍数を示します。",
        "Heart Rate Zones": "心拍ゾーン",
        "Max %d BPM": "最大 %d BPM",
        "Zone %d": "ゾーン%d",
        "Recovery": "回復",
        "60 s after each set": "各セット後60秒",
        "BPM avg": "BPM 平均",
        "Lower SWOLF is better": "SWOLFは低いほど良い",
        "vs. 30-Day Average": "30日平均との比較",
        "Avg %@": "平均 %@",
        "Min": "最小",
        "Avg": "平均",
        "Max": "最大",
        "Day": "日",
        "Week": "週",
        "Month": "月",
        "Year": "年",
        "Compared with the previous period": "前の期間との比較",
        "Active Energy": "アクティブエネルギー",
        "Avg. Heart Rate": "平均心拍数",
        "Training Load": "トレーニング負荷",
        "Analysis": "分析",
        "Training load, CSS, trends and personal bests": "トレーニング負荷、CSS、傾向、自己ベスト",
        "No swims in this period": "この期間のスイム記録なし",
        "Resting heart rate: %d bpm": "安静時心拍数: %d bpm",
        "CSS test": "CSSテスト",
        "400 m time (m:ss)": "400mタイム (分:秒)",
        "200 m time (m:ss)": "200mタイム (分:秒)",
        "Swim 400 m and 200 m all-out with full rest between. Used to calculate Critical Swim Speed.": "400mと200mを十分な休息を挟んで全力で泳ぎます。クリティカルスイムスピードの計算に使います。",
        "Training Load (ACWR)": "トレーニング負荷 (ACWR)",
        "Last 7 vs 28 days": "直近7日 vs 28日",
        "7-day load": "7日間の負荷",
        "Weekly avg (28 days)": "週平均 (28日)",
        "Detraining": "ディトレーニング",
        "Optimal": "最適",
        "Caution": "注意",
        "High risk": "高リスク",
        "Not enough data": "データ不足",
        "Swim with heart rate for a few weeks to see this.": "数週間、心拍数を記録しながら泳ぐと表示されます。",
        "Load is well below your usual. Fitness may decline.": "負荷が普段より大きく低下しています。体力が落ちる可能性があります。",
        "Load matches your recent training (0.8–1.3).": "負荷は最近のトレーニングに見合っています (0.8–1.3)。",
        "Load is rising quickly (1.3–1.5). Add recovery.": "負荷が急上昇しています (1.3–1.5)。回復を取り入れましょう。",
        "A load spike above 1.5 is linked to higher injury risk.": "1.5を超える負荷の急増は、けがのリスク上昇と関連しています。",
        "Critical Swim Speed": "クリティカルスイムスピード",
        "Easy": "イージー",
        "Endurance": "持久力",
        "Threshold": "閾値",
        "Speed": "スピード",
        "Enter your 400 m and 200 m test times in Settings to calculate your threshold pace.": "設定で400mと200mのテストタイムを入力すると、閾値ペースを計算します。",
        "Trends": "傾向",
        "Last 12 weeks": "過去12週間",
        "Efficiency (speed per heartbeat)": "効率 (心拍あたりの速度)",
        "Rising efficiency means you swim faster at the same heart rate.": "効率が上がるほど、同じ心拍数で速く泳げています。",
        "Personal Bests": "自己ベスト",
        "Longest swim": "最長距離",
        "Fastest pace (400 m+)": "最速ペース (400m以上)",
        "Longest time": "最長時間",
        "Biggest week": "最多の週",
        "Training load uses Banister TRIMP from average heart rate. ACWR compares the last 7 days with the 28-day weekly average (Gabbett, 2016). CSS = (T400 − T200) / 2 per 100 m (Wakayoshi, 1992).": "トレーニング負荷は平均心拍数によるBanister TRIMPを使用。ACWRは直近7日間と28日間の週平均を比較します (Gabbett, 2016)。CSS = (T400 − T200) / 2 (100mあたり、Wakayoshi, 1992)。",
        "Aerobic Decoupling": "有酸素デカップリング",
        "1st vs 2nd half": "前半 vs 後半",
        "Under 5%: your aerobic base held up well.": "5%未満: 有酸素能力がしっかり維持されています。",
        "5% or more: heart rate drifted up relative to pace. Build more aerobic base.": "5%以上: ペースに対して心拍数が上昇しました。有酸素の基礎を強化しましょう。",
        "Compared with Your Average": "あなたの平均との比較",
        "Previous 30 days": "過去30日間",
        "Not enough earlier swims to compare.": "比較できる過去の記録がありません。",
        "This swim": "今回",
        "Average": "平均",
    ]

    static let zh: [String: String] = [
        "%.0f%% faster": "快%.0f%%",
        "%.0f%% slower": "慢%.0f%%",
        "Summary": "摘要",
        "Distance": "距离",
        "Last 8 weeks": "最近8周",
        "Highlights": "亮点",
        "Pace": "配速",
        "Swims": "游泳记录",
        "No swims yet": "暂无游泳记录",
        "Start a swim with SwimHR on Apple Watch. It will appear here.": "在 Apple Watch 上使用 SwimHR 开始游泳，记录将显示在这里。",
        "This Week": "本周",
        "Time": "时间",
        "Pool Swim": "泳池游泳",
        "Open Water Swim": "开放水域游泳",
        "Settings": "设置",
        "Privacy Policy": "隐私政策",
        "SwimHR is not a medical device. Heart rate zones and training metrics are estimates for fitness use only.": "SwimHR 不是医疗设备。心率区间和训练指标仅为健身用途的估算值。",
        "Couldn't complete the action": "无法完成操作",
        "Delete": "删除",
        "Cancel": "取消",
        "Delete this swim from Health?": "要从健康中删除这条游泳记录吗？",
        "Only swims recorded by SwimHR can be deleted.": "只能删除由 SwimHR 记录的游泳。",
        "Done": "完成",
        "Language": "语言",
        "System": "跟随系统",
        "Heart Rate": "心率",
        "Used for heart rate zones. A common estimate is 220 minus your age.": "用于计算心率区间。常用估算方法为220减去年龄。",
        "%d swims": "%d次",
        "Max heart rate: %d bpm": "最大心率：%d bpm",
        "Your average pace over the last 30 days is steady at %@/100m.": "最近30天的平均配速稳定在%@/100米。",
        "Your average pace over the last 30 days is %d s/100m faster than the 30 days before.": "最近30天的平均配速比之前30天每100米快%d秒。",
        "Your average pace over the last 30 days is %d s/100m slower than the 30 days before.": "最近30天的平均配速比之前30天每100米慢%d秒。",
        "Workout Details": "体能训练详情",
        "Workout Time": "训练时间",
        "Avg. Pace": "平均配速",
        "Strokes": "划水次数",
        "Avg. SWOLF": "平均SWOLF",
        "Laps": "趟数",
        "Lap": "趟",
        "Avg %d BPM": "平均 %d BPM",
        "Dot shows average heart rate within the session range.": "圆点表示本次训练心率范围内的平均心率。",
        "Heart Rate Zones": "心率区间",
        "Max %d BPM": "最大 %d BPM",
        "Zone %d": "区间%d",
        "Recovery": "恢复",
        "60 s after each set": "每组结束后60秒",
        "BPM avg": "BPM 平均",
        "Lower SWOLF is better": "SWOLF越低越好",
        "vs. 30-Day Average": "与30天平均相比",
        "Avg %@": "平均 %@",
        "Min": "最低",
        "Avg": "平均",
        "Max": "最高",
        "Day": "日",
        "Week": "周",
        "Month": "月",
        "Year": "年",
        "Compared with the previous period": "与上一周期相比",
        "Active Energy": "活动能量",
        "Avg. Heart Rate": "平均心率",
        "Training Load": "训练负荷",
        "Analysis": "分析",
        "Training load, CSS, trends and personal bests": "训练负荷、CSS、趋势和个人最佳",
        "No swims in this period": "此期间没有游泳记录",
        "Resting heart rate: %d bpm": "静息心率：%d bpm",
        "CSS test": "CSS 测试",
        "400 m time (m:ss)": "400米用时（分:秒）",
        "200 m time (m:ss)": "200米用时（分:秒）",
        "Swim 400 m and 200 m all-out with full rest between. Used to calculate Critical Swim Speed.": "以全力分别游400米和200米，中间充分休息。用于计算临界游泳速度。",
        "Training Load (ACWR)": "训练负荷（ACWR）",
        "Last 7 vs 28 days": "近7天 vs 28天",
        "7-day load": "7天负荷",
        "Weekly avg (28 days)": "周平均（28天）",
        "Detraining": "训练不足",
        "Optimal": "最佳",
        "Caution": "注意",
        "High risk": "高风险",
        "Not enough data": "数据不足",
        "Swim with heart rate for a few weeks to see this.": "记录心率游泳几周后即可查看。",
        "Load is well below your usual. Fitness may decline.": "负荷明显低于平时，体能可能下降。",
        "Load matches your recent training (0.8–1.3).": "负荷与近期训练相符（0.8–1.3）。",
        "Load is rising quickly (1.3–1.5). Add recovery.": "负荷上升较快（1.3–1.5），请注意恢复。",
        "A load spike above 1.5 is linked to higher injury risk.": "负荷骤增超过1.5与受伤风险升高相关。",
        "Critical Swim Speed": "临界游泳速度",
        "Easy": "轻松",
        "Endurance": "耐力",
        "Threshold": "阈值",
        "Speed": "速度",
        "Enter your 400 m and 200 m test times in Settings to calculate your threshold pace.": "在设置中输入400米和200米测试成绩，即可计算阈值配速。",
        "Trends": "趋势",
        "Last 12 weeks": "最近12周",
        "Efficiency (speed per heartbeat)": "效率（每次心跳的速度）",
        "Rising efficiency means you swim faster at the same heart rate.": "效率提升意味着在相同心率下游得更快。",
        "Personal Bests": "个人最佳",
        "Longest swim": "最长距离",
        "Fastest pace (400 m+)": "最快配速（400米以上）",
        "Longest time": "最长时间",
        "Biggest week": "最多的一周",
        "Training load uses Banister TRIMP from average heart rate. ACWR compares the last 7 days with the 28-day weekly average (Gabbett, 2016). CSS = (T400 − T200) / 2 per 100 m (Wakayoshi, 1992).": "训练负荷采用基于平均心率的 Banister TRIMP。ACWR 比较近7天与28天周平均（Gabbett, 2016）。CSS = (T400 − T200) / 2，每100米（Wakayoshi, 1992）。",
        "Aerobic Decoupling": "有氧解耦",
        "1st vs 2nd half": "前半程 vs 后半程",
        "Under 5%: your aerobic base held up well.": "低于5%：有氧基础保持良好。",
        "5% or more: heart rate drifted up relative to pace. Build more aerobic base.": "5%及以上：相对配速心率上升，需加强有氧基础。",
        "Compared with Your Average": "与你的平均水平相比",
        "Previous 30 days": "前30天",
        "Not enough earlier swims to compare.": "没有足够的历史记录用于比较。",
        "This swim": "本次",
        "Average": "平均",
    ]
}
