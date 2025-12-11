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
  avatar?: string;
  content: string;
  timestamp: number;
  replyToUsername?: string; // 回复给谁
  likes: number; // 点赞数
  dislikes: number; // 点踩数
  likedBy: string[]; // 点赞用户列表
  dislikedBy: string[]; // 点踩用户列表
}

/**
 * Comment interface - 淘宝风格评论
 */
export interface IComment {
  id: string;
  productId: string;
  username: string;
  avatar?: string; // 用户头像
  content: string;
  timestamp: number;
  likes: number; // 点赞数
  dislikes: number; // 点踩数
  likedBy: string[]; // 点赞用户列表
  dislikedBy: string[]; // 点踩用户列表
  replies: IReply[]; // 回复列表（楼中楼）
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
