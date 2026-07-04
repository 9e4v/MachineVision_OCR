%% 原图读取
img_path = '测试/3.jpg';
img_ori = imread(img_path);
subplot(2,3,1);imshow(img_ori);title('原始图像');
%% 加权灰度化
if size(img_ori,3) == 3
    R = double(img_ori(:,:,1));
    G = double(img_ori(:,:,2));
    B = double(img_ori(:,:,3));
    img_gray = uint8(0.299*R + 0.587*G + 0.114*B);
else
    img_gray = img_ori;
end
subplot(2,3,2);imshow(img_gray);title('灰度图');
%% 高斯滤波降噪
img_smooth = imgaussfilt(img_gray,1.8);
%% 优化OTSU二值化
img_enh = adapthisteq(img_smooth,'ClipLimit',0.02);
level = graythresh(img_enh);
bw = imbinarize(img_enh, level);
bw = ~bw;
bw = bwareaopen(bw,60);
subplot(2,3,3);imshow(bw);title('二值图像(优化OTSU)');
%% 形态学 开运算+闭运算
se_small = strel('disk',1);
se_big = strel('disk',4);
bw_open = imopen(bw, se_small);   % 开：去小噪点
bw_final = imclose(bw_open, se_big);% 闭：填充笔画缺口
subplot(2,3,4);imshow(bw_final);title('形态学优化(开+闭运算)');
%% 连通域筛选+裁剪数字区域
stats = regionprops(bw_final,'BoundingBox','Area');
all_area = [stats.Area];
[~,max_idx] = max(all_area);
box = stats(max_idx).BoundingBox;
expand = 10;
box(1) = max(box(1)-expand,0);
box(2) = max(box(2)-expand,0);
box(3) = box(3)+expand*2;
box(4) = box(4)+expand*2;
img_cut = imcrop(bw_final, box);
subplot(2,3,5);imshow(img_cut);title('裁剪数字区域');
%% 模板匹配识别
template_size = [50,30];
img_cut_resize = imresize(img_cut, template_size);
template_lib = cell(1,10);
% 加载0-9模板并统一处理
for num=0:9
    temp = imread(['数字库\template_',num2str(num),'.png']);
    if size(temp,3)==3
        Rt=double(temp(:,:,1));
        Gt=double(temp(:,:,2));
        Bt=double(temp(:,:,3));
        temp_gray = uint8(0.299*Rt+0.587*Gt+0.114*Bt);
    else
        temp_gray = temp;
    end
    temp_bw = imbinarize(temp_gray,graythresh(temp_gray));
    % 模板同样反转，保证和测试图一致：数字白色、背景黑色
    temp_bw = ~temp_bw;
    temp_resize = imresize(temp_bw,template_size);
    template_lib{num+1} = temp_resize;
end
% 归一化互相关匹配
max_corr = -1;
res_num = -1;
for n=0:9
    corr_map = normxcorr2(img_cut_resize, template_lib{n+1});
    current_val = max(corr_map(:));
    if current_val > max_corr
        max_corr = current_val;
        res_num = n;
    end
end
if max_corr < 0.5
    res_num = -1;
end
%% 结果可视化
subplot(2,3,6);
axis off;
if res_num == -1
    text(0.5,0.5,sprintf('识别失败\n最大匹配系数：%.2f',max_corr),...
        'FontSize',16,'Color','r','HorizontalAlignment','center');
else
    text(0.5,0.5,sprintf('识别结果：%d\n匹配系数：%.2f',res_num,max_corr),...
        'FontSize',16,'HorizontalAlignment','center');
end
fprintf('识别数字：%d，匹配相似度：%.4f\n',res_num,max_corr);