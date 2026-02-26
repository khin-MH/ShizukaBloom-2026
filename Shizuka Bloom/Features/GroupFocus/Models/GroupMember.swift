//
//  GroupMember.swift
//  ShizukaBloom_GroupSample
//
//  Created by cmStudent on 2025/12/23.
//

import Foundation

struct GroupMember: Identifiable {
    let id: String               // uid
    let nickname: String?
    let flowerId: String?
    let isFocusing: Bool
    let avatarEmoji: String?

}
