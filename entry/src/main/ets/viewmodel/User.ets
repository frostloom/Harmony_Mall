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
 * User interface.
 */
export interface IUser {
  /**
   * User name.
   */
  username: string;

  /**
   * User password.
   */
  password: string;

  /**
   * User email (optional).
   */
  email?: string;

  /**
   * User phone (optional).
   */
  phone?: string;

  /**
   * User avatar (optional).
   */
  avatar?: string;
}

/**
 * User class.
 */
export default class User implements IUser {
  username: string;
  password: string;
  email?: string;
  phone?: string;
  avatar?: string;

  constructor(props: IUser) {
    this.username = props.username;
    this.password = props.password;
    this.email = props.email;
    this.phone = props.phone;
    this.avatar = props.avatar;
  }
}

