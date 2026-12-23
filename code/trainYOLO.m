clear;
clc;
close all;

%% 데이터 경로

datasetFolder = "synthetic_magnet_dataset";
labelFolder   = fullfile(datasetFolder, "labels_yolo");

imageFiles = dir(fullfile(datasetFolder, "magnet_*.png"));

numImages = numel(imageFiles);

fprintf("Total images found : %d\n", numImages);

if numImages == 0
    error("No images found.");
end

%% YOLO 중심 좌표를 MATLAB의 좌상단 기준 픽셀 박스로 변환

imageFilename = strings(numImages,1);

magnet = cell(numImages,1);

for k = 1:numImages

    imageName = imageFiles(k).name;

    imagePath = fullfile( imageFiles(k).folder, imageName);

    imageFilename(k) = imagePath;

    I = imread(imagePath);

    [imgH, imgW, ~] = size(I);

    [~, baseName, ~] = fileparts(imageName);

    labelPath = fullfile( labelFolder, baseName + ".txt");

    if ~isfile(labelPath)

        error( "YOLO label does not exist: %s", labelPath);

    end

    data = readmatrix(labelPath);

    if isempty(data)

        error( "Empty YOLO label: %s", labelPath);

    end

    xCenterNorm = data(1,2);
    yCenterNorm = data(1,3);

    widthNorm  = data(1,4);
    heightNorm = data(1,5);

    bboxWidth  = widthNorm  * imgW;
    bboxHeight = heightNorm * imgH;

    xCenter = xCenterNorm * imgW;
    yCenter = yCenterNorm * imgH;

    x = xCenter - bboxWidth/2;
    y = yCenter - bboxHeight/2;

    x = max(1, x);
    y = max(1, y);

    bboxWidth = min( bboxWidth, imgW - x);

    bboxHeight = min( bboxHeight, imgH - y);

    bbox = [
        round(x), round(y), round(bboxWidth), round(bboxHeight)
    ];

    magnet{k} = bbox;

end

dataset = table( imageFilename, magnet);

fprintf("\nDataset table created.\n");
fprintf("Rows = %d\n", height(dataset));

%% 학습 데이터와 검증 데이터 분리

rng(0);

indices = randperm(numImages);

numTrain = floor(0.8 * numImages);

trainIdx = indices(1:numTrain);
valIdx   = indices(numTrain+1:end);

trainingDataTbl   = dataset(trainIdx,:);
validationDataTbl = dataset(valIdx,:);

fprintf("\nTraining images   : %d\n", height(trainingDataTbl));

fprintf("Validation images : %d\n", height(validationDataTbl));

imdsTrain = imageDatastore( trainingDataTbl.imageFilename);

bldsTrain = boxLabelDatastore( trainingDataTbl(:, "magnet"));

trainingData = combine( imdsTrain, bldsTrain);

imdsValidation = imageDatastore( validationDataTbl.imageFilename);

bldsValidation = boxLabelDatastore( validationDataTbl(:, "magnet"));

validationData = combine( imdsValidation, bldsValidation);

inputSize = [416 416 3];

className = "magnet";

%% 앵커 박스 추정

trainingDataForEstimation = transform( trainingData, @(data) preprocessData(data, inputSize));

numAnchors = 6;

[anchors, meanIoU] = estimateAnchorBoxes( trainingDataForEstimation, numAnchors);

fprintf("\nAnchor mean IoU = %.4f\n", meanIoU);

area = anchors(:,1) .* anchors(:,2);

[~, idx] = sort(area, "descend");

anchors = anchors(idx,:);

%% Tiny YOLOv4의 두 검출 헤드에 앵커를 세 개씩 배정한다.

anchorBoxes = {
    anchors(1:3,:)
    anchors(4:6,:)
};

disp("Anchor boxes:");
disp(anchorBoxes);

%% 저장된 모델과 체크포인트를 확인한 뒤 학습 시작점 결정

trainedModelFile = "trainedMagnetYOLO.mat";
checkpointFolder = "yolo_checkpoints";

if ~exist(checkpointFolder, "dir")
    mkdir(checkpointFolder);
end

if isfile(trainedModelFile)

    fprintf("\nExisting trained detector found.\n");
    fprintf("Continue training from trainedMagnetYOLO.mat\n");

    loaded = load(trainedModelFile, "trainedDetector");

    detector = loaded.trainedDetector;

else

    checkpointFiles = dir( fullfile(checkpointFolder, "net_checkpoint__*.mat"));

    if ~isempty(checkpointFiles)

        [~, newestIdx] = max([checkpointFiles.datenum]);

        checkpointPath = fullfile( checkpointFiles(newestIdx).folder, checkpointFiles(newestIdx).name);

        fprintf("\nCheckpoint found.\n");
        fprintf("Resume from:\n%s\n", checkpointPath);

        checkpointData = load(checkpointPath);

        detector = checkpointData.net;

    else

        fprintf("\nNo trained detector or checkpoint found.\n");
        fprintf("Create new Tiny YOLO v4 detector.\n");

        detector = yolov4ObjectDetector( "tiny-yolov4-coco", className, anchorBoxes, InputSize=inputSize);

    end
end

%% 학습 옵션

options = trainingOptions( "adam", InitialLearnRate=0.00001, LearnRateSchedule="none", MiniBatchSize=5, MaxEpochs=7, Shuffle="every-epoch", ValidationData=validationData, ValidationFrequency=20, VerboseFrequency=10, Plots="training-progress", ExecutionEnvironment="auto", CheckpointPath=checkpointFolder, CheckpointFrequency=20, CheckpointFrequencyUnit="iteration");

%% 검출기 학습

[trainedDetector, info] = trainYOLOv4ObjectDetector( trainingData, detector, options);

save( "trainedMagnetYOLO.mat", "trainedDetector", "info");

fprintf("\n");
fprintf("==============================\n");
fprintf("YOLO training complete\n");
fprintf("==============================\n");
fprintf("Saved as trainedMagnetYOLO.mat\n");

%% 검증 이미지 한 장으로 검출 결과 확인

testImage = imread( validationDataTbl.imageFilename(1));

[bboxes, scores, labels] = detect( trainedDetector, testImage, Threshold=0.2);

result = insertObjectAnnotation( testImage, "rectangle", bboxes, scores);

figure;
imshow(result);

title("YOLO Magnet Detection");

function data = preprocessData(data, targetSize)

for i = 1:size(data,1)

    I = data{i,1};

    imgSize = size(I);

    bboxes = data{i,2};

    I = im2single( imresize( I, targetSize(1:2)));

    scale = targetSize(1:2) ./ imgSize(1:2);

    bboxes = bboxresize( bboxes, scale);

    data(i,1:2) = {
        I, bboxes
    };

end

end
