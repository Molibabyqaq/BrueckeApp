import Foundation

public enum CEFRLevel: String, Codable, CaseIterable, Identifiable, Sendable {
    case a1 = "A1"
    case a2 = "A2"
    case b1 = "B1"
    case b2 = "B2"
    case c1 = "C1"

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .a1: return "A1 入门"
        case .a2: return "A2 进阶"
        case .b1: return "B1 独立"
        case .b2: return "B2 进阶留学"
        case .c1: return "C1 考级冲刺"
        }
    }

    public var isIncludedInV1: Bool {
        self == .a1 || self == .a2
    }

    public var roadmapHint: String {
        switch self {
        case .a1: return "基础生存与高频同源词"
        case .a2: return "日常口语、留学生活与基础职场"
        case .b1: return "即将扩展：独立交流与歌德 B1 核心"
        case .b2: return "即将扩展：专业学习与职场讨论"
        case .c1: return "终极目标：歌德 C1 / 德福 / DSH 学术词汇"
        }
    }
}

public enum GrammaticalGender: String, Codable, CaseIterable, Identifiable, Sendable {
    case masculine
    case feminine
    case neuter
    case pluralOnly

    public var id: String { rawValue }

    public var article: String {
        switch self {
        case .masculine: return "der"
        case .feminine: return "die"
        case .neuter: return "das"
        case .pluralOnly: return "die"
        }
    }

    public var shortLabel: String {
        switch self {
        case .masculine: return "der · 阳"
        case .feminine: return "die · 阴"
        case .neuter: return "das · 中"
        case .pluralOnly: return "die · 复"
        }
    }

    public var fullChineseLabel: String {
        switch self {
        case .masculine: return "阳性 (der)"
        case .feminine: return "阴性 (die)"
        case .neuter: return "中性 (das)"
        case .pluralOnly: return "仅复数 (die Pl.)"
        }
    }
}

public enum PartOfSpeech: String, Codable, CaseIterable, Identifiable, Sendable {
    case noun
    case verb
    case adjective
    case adverb
    case phrase

    public var id: String { rawValue }

    public var chineseLabel: String {
        switch self {
        case .noun: return "名词"
        case .verb: return "动词"
        case .adjective: return "形容词"
        case .adverb: return "副词"
        case .phrase: return "短语"
        }
    }

    public var abbrev: String {
        switch self {
        case .noun: return "n."
        case .verb: return "v."
        case .adjective: return "adj."
        case .adverb: return "adv."
        case .phrase: return "phr."
        }
    }
}

public enum BridgeType: String, Codable, CaseIterable, Identifiable, Sendable {
    case cognate
    case soundShift
    case falseFriend
    case compound
    case spokenIdiom
    case coreVocab

    public var id: String { rawValue }

    public var badgeTitle: String {
        switch self {
        case .cognate: return "英德同源"
        case .soundShift: return "辅音推移"
        case .falseFriend: return "假朋友警示"
        case .compound: return "复合词拆解"
        case .spokenIdiom: return "地道口语"
        case .coreVocab: return "核心高频"
        }
    }

    public var isWarning: Bool {
        self == .falseFriend
    }
}

public enum LearningScenario: String, Codable, CaseIterable, Identifiable, Sendable {
    case cognates
    case dailySpoken
    case studyGermany
    case workGermany
    case falseFriends

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .cognates: return "英德同源"
        case .dailySpoken: return "日常口语"
        case .studyGermany: return "德国留学"
        case .workGermany: return "德国职场"
        case .falseFriends: return "假朋友避坑"
        }
    }

    public var iconName: String {
        switch self {
        case .cognates: return "link.circle.fill"
        case .dailySpoken: return "bubble.left.and.bubble.right.fill"
        case .studyGermany: return "graduationcap.fill"
        case .workGermany: return "briefcase.fill"
        case .falseFriends: return "exclamationmark.triangle.fill"
        }
    }
}

public enum StudyDirection: String, Codable, CaseIterable, Identifiable, Sendable {
    case deToZh
    case zhToDe
    case enToDe
    case zhToEn

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .deToZh: return "德 → 中英"
        case .zhToDe: return "中 → 德"
        case .enToDe: return "英 → 德"
        case .zhToEn: return "中 → 英"
        }
    }

    public var subtitle: String {
        switch self {
        case .deToZh: return "德语认读与词性提取（主线）"
        case .zhToDe: return "中文母语直译德语（口语输出）"
        case .enToDe: return "用已知英语快速联想德语"
        case .zhToEn: return "同步巩固英语核心词与搭配"
        }
    }

    public var isEnglishFocus: Bool {
        self == .zhToEn
    }
}

public enum QuizMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case articleBlitz
    case spellingDictation
    case falseFriends
    case englishSync

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .articleBlitz: return "Der / Die / Das 闪电战"
        case .spellingDictation: return "德语听写与变音特训"
        case .falseFriends: return "假朋友排雷挑战"
        case .englishSync: return "中 → 英德双语桥接测"
        }
    }

    public var subtitle: String {
        switch self {
        case .articleBlitz: return "攻克名词三性记忆，附后缀规律即时解析"
        case .spellingDictation: return "内置 ä ö ü ß 快捷条，校验首字母大写规范"
        case .falseFriends: return "专门识别最容易被英语直觉误导的德语词"
        case .englishSync: return "以中文为底，同时检验德语主词与英语对应表达"
        }
    }

    public var iconName: String {
        switch self {
        case .articleBlitz: return "paintpalette.fill"
        case .spellingDictation: return "keyboard.fill"
        case .falseFriends: return "shield.lefthalf.filled.trianglebadge.exclamationmark"
        case .englishSync: return "arrow.left.arrow.right.circle.fill"
        }
    }
}

public enum EnglishAccent: String, Codable, CaseIterable, Identifiable, Sendable {
    case us = "en-US"
    case uk = "en-GB"

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .us: return "美式英语 (US)"
        case .uk: return "英式英语 (UK)"
        }
    }
}
