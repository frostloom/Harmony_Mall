/*
 * Copyright (c) 2023 Huawei Device Co., Ltd.
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

/**
 * Reply interface - 楼中楼回复
 */
export interface IReply {
  id: string;
  commentId: string;
  username: string;
  nickname?: string; // 用户昵称（显示用）
  avatar?: string;
  content: string;
  timestamp: number;
  replyToUsername?: string; // 回复给谁
  replyToNickname?: string; // 回复给谁的昵称
  likes: number; // 点赞数
  dislikes: number; // 点踩数
  likedBy: string[]; // 点赞用户列表
  dislikedBy: string[]; // 点踩用户列表
  userVote?: string; // 当前用户的投票状态: 'like', 'dislike', 或 null
}

/**
 * Comment interface - 淘宝风格评论
 */
export interface IComment {
  id: string;
  productId: string;
  username: string;
  nickname?: string; // 用户昵称（显示用）
  avatar?: string; // 用户头像
  content: string;
  timestamp: number;
  likes: number; // 点赞数
  dislikes: number; // 点踩数
  likedBy: string[]; // 点赞用户列表
  dislikedBy: string[]; // 点踩用户列表
  replies: IReply[]; // 回复列表（楼中楼）
  userVote?: string; // 当前用户的投票状态: 'like', 'dislike', 或 null
}

/**
 * Comment class
 */
export default class Comment implements IComment {
  id: string;
  productId: string;
  username: string;
  avatar?: string;
  content: string;
  timestamp: number;
  likes: number;
  dislikes: number;
  likedBy: string[];
  dislikedBy: string[];
  replies: IReply[];

  constructor(props: IComment) {
    this.id = props.id;
    this.productId = props.productId;
    this.username = props.username;
    this.avatar = props.avatar;
    this.content = props.content;
    this.timestamp = props.timestamp;
    this.likes = props.likes || 0;
    this.dislikes = props.dislikes || 0;
    this.likedBy = props.likedBy || [];
    this.dislikedBy = props.dislikedBy || [];
    this.replies = props.replies || [];
  }
}

/**
 * 复制 IReply 对象并可选覆盖属性
 */
export function copyReply(r: IReply, overrides?: Partial<IReply>): IReply {
  return {
    id: overrides?.id !== undefined ? overrides.id : r.id,
    commentId: overrides?.commentId !== undefined ? overrides.commentId : r.commentId,
    username: overrides?.username !== undefined ? overrides.username : r.username,
    avatar: overrides?.avatar !== undefined ? overrides.avatar : r.avatar,
    content: overrides?.content !== undefined ? overrides.content : r.content,
    timestamp: overrides?.timestamp !== undefined ? overrides.timestamp : r.timestamp,
    replyToUsername: overrides?.replyToUsername !== undefined ? overrides.replyToUsername : r.replyToUsername,
    likes: overrides?.likes !== undefined ? overrides.likes : r.likes,
    dislikes: overrides?.dislikes !== undefined ? overrides.dislikes : r.dislikes,
    likedBy: overrides?.likedBy !== undefined ? overrides.likedBy : r.likedBy,
    dislikedBy: overrides?.dislikedBy !== undefined ? overrides.dislikedBy : r.dislikedBy,
    userVote: overrides?.userVote !== undefined ? overrides.userVote : r.userVote
  };
}

/**
 * 复制 IComment 对象并可选覆盖属性
 */
export function copyComment(c: IComment, overrides?: Partial<IComment>): IComment {
  return {
    id: overrides?.id !== undefined ? overrides.id : c.id,
    productId: overrides?.productId !== undefined ? overrides.productId : c.productId,
    username: overrides?.username !== undefined ? overrides.username : c.username,
    avatar: overrides?.avatar !== undefined ? overrides.avatar : c.avatar,
    content: overrides?.content !== undefined ? overrides.content : c.content,
    timestamp: overrides?.timestamp !== undefined ? overrides.timestamp : c.timestamp,
    likes: overrides?.likes !== undefined ? overrides.likes : c.likes,
    dislikes: overrides?.dislikes !== undefined ? overrides.dislikes : c.dislikes,
    likedBy: overrides?.likedBy !== undefined ? overrides.likedBy : c.likedBy,
    dislikedBy: overrides?.dislikedBy !== undefined ? overrides.dislikedBy : c.dislikedBy,
    replies: overrides?.replies !== undefined ? overrides.replies : c.replies,
    userVote: overrides?.userVote !== undefined ? overrides.userVote : c.userVote
  };
}
