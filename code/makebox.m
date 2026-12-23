clear;
clc;
close all;

datasetFolder = "synthetic_magnet_dataset";
labelFolder = fullfile(datasetFolder, "labels_yolo");

if ~exist(labelFolder, "dir")
    mkdir(labelFolder);
end

%% 실제 이미지 11장만 불러오기
imageFiles = dir(fullfile( datasetFolder, "magnet_real_*.png"));

fprintf("Real images found: %d\n", numel(imageFiles));

%% 실제 촬영 이미지 라벨링
for k = 1:numel(imageFiles)

    imageName = imageFiles(k).name;
    imagePath = fullfile(datasetFolder, imageName);

    [~, baseName, ~] = fileparts(imageName);
    labelPath = fullfile(labelFolder, baseName + ".txt");

    % 이미 라벨이 있다면 건너뛰기
    if isfile(labelPath)
        continue;
    end

    I = imread(imagePath);
    [imgH, imgW, ~] = size(I);

    fig = figure;
    imshow(I);

    title(sprintf("Image %d/%d - Draw Magnet Box", k, numel(imageFiles)));

    % 마우스로 자석 영역 지정
    roi = drawrectangle("Color", "green");

    % 사각형 더블클릭으로 확정
    wait(roi);

    bbox = roi.Position;

    % 이미지 범위 안으로 제한
    x1 = max(1, bbox(1));
    y1 = max(1, bbox(2));
    x2 = min(imgW, bbox(1) + bbox(3));
    y2 = min(imgH, bbox(2) + bbox(4));

    if x2 <= x1 || y2 <= y1
        error("Invalid bounding box: %s", imageName);
    end

    xc = ((x1 + x2)/2) / imgW;
    yc = ((y1 + y2)/2) / imgH;
    w = (x2 - x1) / imgW;
    h = (y2 - y1) / imgH;

    fid = fopen(labelPath, "w");

    fprintf(fid, "0 %.6f %.6f %.6f %.6f\n", xc, yc, w, h);

    fclose(fid);
    close(fig);

    fprintf("Saved: %s\n", labelPath);
end

disp("Labeling complete!");
