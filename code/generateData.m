clear;
clc;
close all;

%% 합성 영상 설정

imagesPerBackground = 5;
numBackgrounds = 10;

numImages = imagesPerBackground * numBackgrounds;

outputFolder = "synthetic_magnet_dataset";
labelFolder  = fullfile(outputFolder, "labels_yolo");

outputSize = [512 512];

imgH = outputSize(1);
imgW = outputSize(2);

%% 카메라 설정

camPos = [0 -200 100];
camTarget = [0 0 0];
camUp = [0 0 1];

camVAList = [20 30 40 50 60];

whiteThreshold = 245;

pasteMargin = 10;

bgColors = [

    1.00 1.00 1.00     % 1 white

    0.95 0.95 0.95     % 2 light gray

    0.80 0.80 0.80     % 3 gray

    0.60 0.60 0.60     % 4 dark gray

    0.80 0.90 1.00     % 5 very light blue

    0.50 0.70 1.00     % 6 blue

    0.15 0.35 0.80     % 7 deep blue

    0.85 0.95 0.85     % 8 light green

    0.95 0.90 0.75     % 9 beige

    0.85 0.85 0.95     % 10 light purple

];

if ~exist(outputFolder, "dir")
    mkdir(outputFolder);
end

if ~exist(labelFolder, "dir")
    mkdir(labelFolder);
end

%% 기존 파일과 번호가 겹치지 않도록 시작 번호 설정

existingFiles = dir(fullfile(outputFolder, "magnet_*.png"));

if isempty(existingFiles)

    highestImageNumber = 0;

else

    imageNumbers = [];

    for i = 1:numel(existingFiles)

        currentName = existingFiles(i).name;

        token = regexp( currentName, 'magnet_(\d+)\.png', 'tokens', 'once');

        if ~isempty(token)

            imageNumbers(end+1) = str2double(token{1});

        end

    end

    if isempty(imageNumbers)

        highestImageNumber = 0;

    else

        highestImageNumber = max(imageNumbers);

    end

end

startIndex = highestImageNumber + 1;

fprintf("\n");
fprintf("==============================\n");
fprintf("DATA GENERATION START\n");
fprintf("==============================\n");

fprintf( "Existing images       : %d\n", numel(existingFiles));

fprintf( "Highest image number  : %d\n", highestImageNumber);

fprintf( "Start index           : %d\n", startIndex);

fprintf( "Background types      : %d\n", numBackgrounds);

fprintf( "Images per background : %d\n", imagesPerBackground);

fprintf( "Total new images      : %d\n", numImages);

fprintf("==============================\n\n");

fileName = strings(numImages,1);

rxLabel = zeros(numImages,1);
ryLabel = zeros(numImages,1);
rzLabel = zeros(numImages,1);

nxLabel = zeros(numImages,1);
nyLabel = zeros(numImages,1);
nzLabel = zeros(numImages,1);

bgIndexLabel = zeros(numImages,1);
camVALabel = zeros(numImages,1);

bboxXLabel = zeros(numImages,1);
bboxYLabel = zeros(numImages,1);
bboxWLabel = zeros(numImages,1);
bboxHLabel = zeros(numImages,1);

%% 학습 이미지와 라벨 생성

for k = 1:numImages

    bgIdx = ceil(k / imagesPerBackground);

    bgColor = bgColors(bgIdx,:);

    indexInBackground = mod(k-1, imagesPerBackground) + 1;

camVA = camVAList(indexInBackground);
    % 자석 모델 생성

    magnet = MagnetModel();

    % 축별 회전각 무작위 설정

    rx = 360 * rand;
    ry = 360 * rand;
    rz = 360 * rand;

    rotated = MagnetRotation( magnet, rx, ry, rz);

    % N극 방향 벡터

    n0 = [0; 0; 1];

    nVec = rotated.R * n0;

    % 흰 배경에서 자석 마스크를 먼저 추출한 뒤 새 배경과 합성한다.

    fig = figure( "Visible", "off", "Color", "white", "Position", [100 100 imgW imgH]);

    ax = axes(fig);

    ax.Position = [0 0 1 1];

    hold(ax, "on");

    axis(ax, "equal");
    axis(ax, "off");

    surf(ax, rotated.X, rotated.Y, rotated.Z, magnet.C, "FaceColor", "texturemap", "EdgeColor", "none");

    % 윗면

    fill3(ax, rotated.xTop, rotated.yTop, rotated.zTop, magnet.redColor, "EdgeColor", "none");

    % 아랫면

    fill3(ax, rotated.xBottom, rotated.yBottom, rotated.zBottom, magnet.blackColor, "EdgeColor", "none");

    % 카메라 설정

    camproj(ax, "perspective");

    campos(ax, camPos);
    camtarget(ax, camTarget);
    camup(ax, camUp);

    camva(ax, camVA);

    camlight(ax, "headlight");

    lighting(ax, "gouraud");

    drawnow;

    frame = getframe(fig);

    Irender = frame2im(frame);

    close(fig);

    R = Irender(:,:,1);
    G = Irender(:,:,2);
    B = Irender(:,:,3);

    whiteMask = R >= whiteThreshold & G >= whiteThreshold & B >= whiteThreshold;

    magnetMask = ~whiteMask;

    magnetMask = bwareaopen( magnetMask, 20);

    magnetMask = imfill( magnetMask, "holes");

    % 가장 큰 연결 영역을 자석으로 선택

    stats = regionprops( magnetMask, "Area", "BoundingBox", "PixelIdxList");

    if isempty(stats)

        warning( "Magnet mask not found at image %d", k);

        continue;

    end

    [~, largestIdx] = max([stats.Area]);

    cleanMask = false(size(magnetMask));

    cleanMask( stats(largestIdx).PixelIdxList) = true;

    magnetMask = cleanMask;

    bboxRender = stats(largestIdx).BoundingBox;

    x1 = max( 1, floor(bboxRender(1)));

    y1 = max( 1, floor(bboxRender(2)));

    x2 = min( size(Irender,2), ceil( bboxRender(1) + bboxRender(3) - 1));

    y2 = min( size(Irender,1), ceil( bboxRender(2) + bboxRender(4) - 1));

    magnetPatch = Irender( y1:y2, x1:x2, :);

    maskPatch = magnetMask( y1:y2, x1:x2);

    patchH = size(magnetPatch,1);

    patchW = size(magnetPatch,2);

    finalImage = generateProceduralBackground(imgH, imgW);

    minPasteX = 1 + pasteMargin;

    minPasteY = 1 + pasteMargin;

    maxPasteX = imgW - patchW - pasteMargin + 1;

    maxPasteY = imgH - patchH - pasteMargin + 1;

    if maxPasteX < minPasteX || maxPasteY < minPasteY

        warning( "Magnet patch too large at image %d", k);

        continue;

    end

    pasteX = randi( [minPasteX maxPasteX]);

    pasteY = randi( [minPasteY maxPasteY]);

    roi = finalImage( pasteY:pasteY+patchH-1, pasteX:pasteX+patchW-1, :);

    for c = 1:3

        bgChannel = roi(:,:,c);

        magnetChannel = magnetPatch(:,:,c);

        bgChannel(maskPatch) = magnetChannel(maskPatch);

        roi(:,:,c) = bgChannel;

    end

    finalImage( pasteY:pasteY+patchH-1, pasteX:pasteX+patchW-1, :) = roi;

    finalMask = false(imgH, imgW);

    finalMask( pasteY:pasteY+patchH-1, pasteX:pasteX+patchW-1) = maskPatch;

    finalStats = regionprops( finalMask, "Area", "BoundingBox");

    if isempty(finalStats)

        warning( "Final bbox not found at image %d", k);

        continue;

    end

    [~, finalIdx] = max([finalStats.Area]);

    bbox = finalStats(finalIdx).BoundingBox;

    x = bbox(1);
    y = bbox(2);
    w = bbox(3);
    h = bbox(4);

    xCenter = x + w/2;

    yCenter = y + h/2;

    xCenterNorm = xCenter / imgW;

    yCenterNorm = yCenter / imgH;

    widthNorm = w / imgW;

    heightNorm = h / imgH;

    imageIndex = startIndex + k - 1;

    imageName = sprintf( "magnet_%04d.png", imageIndex);

    imagePath = fullfile( outputFolder, imageName);

    imwrite( finalImage, imagePath);

    [~, baseName, ~] = fileparts(imageName);

    labelPath = fullfile( labelFolder, baseName + ".txt");

    fid = fopen( labelPath, "w");

    if fid == -1

        error( "Could not create label: %s", labelPath);

    end

    fprintf( fid, "%d %.6f %.6f %.6f %.6f\n", 0, xCenterNorm, yCenterNorm, widthNorm, heightNorm);

    fclose(fid);

    fileName(k) = imageName;

    rxLabel(k) = rx;
    ryLabel(k) = ry;
    rzLabel(k) = rz;

    nxLabel(k) = nVec(1);
    nyLabel(k) = nVec(2);
    nzLabel(k) = nVec(3);

    bgIndexLabel(k) = bgIdx;

    camVALabel(k) = camVA;

    bboxXLabel(k) = x;

    bboxYLabel(k) = y;

    bboxWLabel(k) = w;

    bboxHLabel(k) = h;

    fprintf( "%3d / %3d | BG %2d | camVA %2d | rx %6.1f ry %6.1f rz %6.1f | %s\n", k, numImages, bgIdx, camVA, rx, ry, rz, imageName);

end

newLabels = table( fileName, rxLabel, ryLabel, rzLabel, nxLabel, nyLabel, nzLabel, bgIndexLabel, camVALabel, bboxXLabel, bboxYLabel, bboxWLabel, bboxHLabel);

validRows = fileName ~= "";

newLabels = newLabels(validRows,:);

csvPath = fullfile( outputFolder, "labels.csv");

%% 이전 라벨에 새 결과 추가

if isfile(csvPath)

    oldLabels = readtable( csvPath, "TextType", "string");

    if width(oldLabels) == width(newLabels) && all(strcmp( oldLabels.Properties.VariableNames, newLabels.Properties.VariableNames))

        labels = [oldLabels; newLabels];

        writetable( labels, csvPath);

    else

        warning( "Existing labels.csv has different columns.");

        testCSVPath = fullfile( outputFolder, "labels_new.csv");

        writetable( newLabels, testCSVPath);

        fprintf( "New CSV saved separately: %s\n", testCSVPath);

    end

else

    labels = newLabels;

    writetable( labels, csvPath);

end

finalImageFiles = dir(fullfile( outputFolder, "magnet_*.png"));

finalYOLOFiles = dir(fullfile( labelFolder, "magnet_*.txt"));

fprintf("\n");
fprintf("==============================\n");
fprintf("GENERATION COMPLETE\n");
fprintf("==============================\n");

fprintf( "New images generated : %d\n", height(newLabels));

fprintf( "Total PNG files      : %d\n", numel(finalImageFiles));

fprintf( "Total YOLO labels    : %d\n", numel(finalYOLOFiles));

fprintf("==============================\n");
