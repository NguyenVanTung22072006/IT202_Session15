create table session15;
use session15;

create table users (
    user_id int auto_increment primary key,
    username varchar(50) not null unique,
    password varchar(255) not null,
    email varchar(100) not null unique,
    created_at datetime default current_timestamp
) engine=innodb;

create table posts (
    post_id int auto_increment primary key,
    user_id int not null,
    content text not null,
    created_at datetime default current_timestamp,

    constraint fk_posts_user
        foreign key (user_id)
        references users(user_id)
        on delete cascade
) engine=innodb;

create table comments (
    comment_id int auto_increment primary key,
    post_id int not null,
    user_id int not null,
    content text not null,
    created_at datetime default current_timestamp,

    constraint fk_comments_post
        foreign key (post_id)
        references posts(post_id)
        on delete cascade,

    constraint fk_comments_user
        foreign key (user_id)
        references users(user_id)
        on delete cascade
) engine=innodb;

create table likes (
    user_id int not null,
    post_id int not null,
    created_at datetime default current_timestamp,

    primary key (user_id, post_id),

    constraint fk_likes_user
        foreign key (user_id)
        references users(user_id)
        on delete cascade,

    constraint fk_likes_post
        foreign key (post_id)
        references posts(post_id)
        on delete cascade
) engine=innodb;

create table friends (
    user_id int not null,
    friend_id int not null,
    status varchar(20) default 'pending',
    created_at datetime default current_timestamp,

    primary key (user_id, friend_id),

    constraint fk_friends_user
        foreign key (user_id)
        references users(user_id)
        on delete cascade,

    constraint fk_friends_friend
        foreign key (friend_id)
        references users(user_id)
        on delete cascade,

    constraint chk_friend_status
        check (status in ('pending', 'accepted'))
) engine=innodb;


-- Bài 1
create table user_log (
    log_id int auto_increment primary key,
    user_id int,
    action varchar(50),
    log_time datetime default current_timestamp
) engine=innodb;

delimiter $$

create procedure sp_register_user(
    in p_username varchar(50),
    in p_password varchar(255),
    in p_email varchar(100)
)
begin
    if exists (select 1 from users where username = p_username) then
        signal sqlstate '45000'
        set message_text = 'username da ton tai';
    end if;

    if exists (select 1 from users where email = p_email) then
        signal sqlstate '45000'
        set message_text = 'email da ton tai';
    end if;

    insert into users(username, password, email)
    values (p_username, p_password, p_email);
end$$

delimiter ;

delimiter $$

create trigger trg_user_register
after insert on users
for each row
begin
    insert into user_log(user_id, action)
    values (new.user_id, 'register');
end$$

delimiter ;

call sp_register_user('an', '123', 'an@gmail.com');
call sp_register_user('binh', '123', 'binh@gmail.com');
call sp_register_user('chi', '123', 'chi@gmail.com');

select * from users;
select * from user_log;

call sp_register_user('an', '123', 'an2@gmail.com');



-- Bài 2 
create table post_log (
    log_id int auto_increment primary key,
    post_id int,
    action varchar(50),
    log_time datetime default current_timestamp
) engine=innodb;

delimiter $$

create procedure sp_create_post(
    in p_user_id int,
    in p_content text
)
begin
    if p_content is null or char_length(trim(p_content)) = 0 then
        signal sqlstate '45000'
        set message_text = 'noi dung khong duoc rong';
    end if;

    insert into posts(user_id, content)
    values (p_user_id, p_content);
end$$

delimiter ;

delimiter $$

create trigger trg_post_create
after insert on posts
for each row
begin
    insert into post_log(post_id, action)
    values (new.post_id, 'create post');
end$$

delimiter ;

call sp_create_post(1, 'bai viet thu 1');
call sp_create_post(1, 'bai viet thu 2');
call sp_create_post(2, 'hello world');

select * from posts;
select * from post_log;

-- test lỗi
call sp_create_post(1, '');



-- Bài 3 
alter table posts
add like_count int default 0;

delimiter $$

create trigger trg_like_insert
after insert on likes
for each row
begin
    update posts
    set like_count = like_count + 1
    where post_id = new.post_id;
end$$

delimiter ;

delimiter $$

create trigger trg_like_delete
after delete on likes
for each row
begin
    update posts
    set like_count = like_count - 1
    where post_id = old.post_id;
end$$

delimiter ;

insert into likes values (1, 1, now());
insert into likes values (2, 1, now());

select post_id, like_count from posts;

delete from likes where user_id = 2 and post_id = 1;

select post_id, like_count from posts;

-- test like trùng
insert into likes values (1, 1, now());



-- Bài 4 
delimiter $$

create procedure sp_send_friend_request(
    in p_sender_id int,
    in p_receiver_id int
)
begin
    if p_sender_id = p_receiver_id then
        signal sqlstate '45000'
        set message_text = 'khong the tu ket ban voi chinh minh';
    end if;

    if exists (
        select 1 from friends
        where user_id = p_sender_id and friend_id = p_receiver_id
    ) then
        signal sqlstate '45000'
        set message_text = 'loi moi da ton tai';
    end if;

    insert into friends(user_id, friend_id, status)
    values (p_sender_id, p_receiver_id, 'pending');
end$$

delimiter ;
call sp_send_friend_request(1, 2);
call sp_send_friend_request(1, 3);

select * from friends;

-- test lỗi
call sp_send_friend_request(1, 1);
call sp_send_friend_request(1, 2);



-- Bài 5 
delimiter $$

create trigger trg_accept_friend
after update on friends
for each row
begin
    if old.status = 'pending' and new.status = 'accepted' then
        insert ignore into friends(user_id, friend_id, status)
        values (new.friend_id, new.user_id, 'accepted');
    end if;
end$$

delimiter ;

update friends
set status = 'accepted'
where user_id = 1 and friend_id = 2;

select * from friends;
