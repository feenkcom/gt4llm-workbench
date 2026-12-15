"
I build a new GT image for each work session with gt-installer local-build (what curl https://dl.feenk.com/scripts/mac.sh | bash runs), so each image has its own git repositories under pharo-local/iceberg. The installer is downloaded once per tag into downloads/, then run with explicit arguments into the work session's image/ folder; its stage lines are the step's progress, and cancel stops the installer with all its children. The installation records the build kind, the release number from gtoolkit.yaml and the gtoolkit commit.
"
Class {
	#name : 'GtLLocalBuildImageSource',
	#superclass : 'GtLImageSource',
	#instVars : [
		'buildVersion',
		'installerTag',
		'installerPath',
		'openGtWorld',
		'icebergLocation',
		'timeout',
		'freeBytes'
	],
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'instance creation' }
GtLLocalBuildImageSource class >> buildVersion: aString [
	^ self new buildVersion: aString
]

{ #category : 'accessing' }
GtLLocalBuildImageSource class >> defaultInstallerTag [
	^ 'v0.214.0'
]

{ #category : 'form' }
GtLLocalBuildImageSource class >> formLabel [
	<gtLWorkbenchFormChoice: 1>
	^ 'Local build'
]

{ #category : 'persistence' }
GtLLocalBuildImageSource class >> jsonType [
	^ 'localBuild'
]

{ #category : 'form' }
GtLLocalBuildImageSource class >> useFormText: aString in: aRequest [
	aRequest useLocalBuild: aString
]

{ #category : 'steps' }
GtLLocalBuildImageSource >> addProvisioningStepsTo: anOperation for: aWorkSession [
	(anOperation
		addStep: 'Check disk space'
		do: [ :aStep | self checkDiskSpaceFor: aWorkSession step: aStep ])
		beGuard: 'refuses when the disk has too little space for a build; nothing is built yet'.
	installerPath
		ifNil: [ (anOperation
				addStep: 'Download gt-installer ' , installerTag
				do: [ :aStep | self ensureInstallerFor: aWorkSession step: aStep ])
				intent: 'downloads gt-installer, or reuses it' ].
	(anOperation
		addStep: 'Build image (gt-installer local-build ' , buildVersion , ')'
		do: [ :aStep | self buildFor: aWorkSession step: aStep ])
		intent: 'builds the image into the installation folder (long)'.
	(anOperation
		addStep: 'Record version'
		do: [ :aStep | self recordVersionOf: aWorkSession step: aStep ])
		intent: 'records the version of the built image'
]

{ #category : 'provisioning' }
GtLLocalBuildImageSource >> buildFor: aWorkSession step: aStep [
	| anExitCode |
	anExitCode := aStep
			runLong: (self installerCommandFor: aWorkSession)
			exitCodeFile: aWorkSession directory / 'logs' / 'local-build.exit'
			timeout: timeout
			progress: [ self reportStagesOf: aWorkSession on: aStep ].
	self reportStagesOf: aWorkSession on: aStep.
	anExitCode = 0
		ifFalse: [ self
				error: 'gt-installer local-build failed with exit code ' , anExitCode printString
						, ' after: ' , (self lastStageOf: aWorkSession)
						, ' (see logs/local-build.log)' ].
	(aWorkSession installation imageFile notNil
		and: [ aWorkSession installation vmExecutable exists ])
		ifFalse: [ self
				error: 'gt-installer ended without an image and a VM in '
						, aWorkSession installation directory fullName ].
	aStep
		progress: (self stagesOf: aWorkSession) size
		of: (self stagesOf: aWorkSession) size
		unit: #stages
]

{ #category : 'accessing' }
GtLLocalBuildImageSource >> buildKind [
	^ 'local build'
]

{ #category : 'accessing' }
GtLLocalBuildImageSource >> buildVersion [
	^ buildVersion
]

{ #category : 'accessing' }
GtLLocalBuildImageSource >> buildVersion: aString [
	buildVersion := aString
]

{ #category : 'provisioning' }
GtLLocalBuildImageSource >> checkDiskSpaceFor: aWorkSession step: aStep [
	freeBytes := nil.
	(self hasFreeSpaceFor: aWorkSession workbench)
		ifFalse: [ self error: (self diskSpaceProblemFor: aWorkSession workbench) ].
	aStep
		message: ((self freeBytesFor: aWorkSession workbench) / 1073741824) rounded printString
				, ' GB free'
]

{ #category : 'validation' }
GtLLocalBuildImageSource >> diskSpaceProblemFor: aWorkbench [
	^ 'not enough disk space for a local build: '
		, ((self freeBytesFor: aWorkbench) / 1048576) rounded printString
		, ' MB free under ' , aWorkbench layout root fullName , ', '
		, (self requiredFreeBytes / 1048576) rounded printString , ' MB needed'
]

{ #category : 'provisioning' }
GtLLocalBuildImageSource >> ensureInstallerFor: aWorkSession step: aStep [
	| aDownload |
	aDownload := self installerDownloadIn: aWorkSession workbench.
	aDownload ensureFor: aWorkSession step: aStep.
	aStep
		run: (GtLCommand
				executable: '/bin/chmod'
				arguments: {'+x'.
						aDownload file fullName})
]

{ #category : 'progress' }
GtLLocalBuildImageSource >> expectedStageCount [
	"Stage lines of gt-installer v0.214.0 local-build, seen live on 2026-12-02: 9 with --no-gt-world (probe, 504 s), 10 with the GT world ('Setting up GtWorld...', live create, 507 s)."

	^ openGtWorld ifTrue: [ 10 ] ifFalse: [ 9 ]
]

{ #category : 'form' }
GtLLocalBuildImageSource >> formCaption [
	^ 'Version to build: bleeding-edge, latest-release or vX.Y.Z (about 9 minutes, 1.7 GB, own git repositories)'
]

{ #category : 'form' }
GtLLocalBuildImageSource >> formChoice [
	^ #localBuild
]

{ #category : 'form' }
GtLLocalBuildImageSource >> formText [
	^ buildVersion
]

{ #category : 'validation' }
GtLLocalBuildImageSource >> freeBytesFor: aWorkbench [
	"Measured once per source instance: validation runs on every keystroke of the form."

	^ freeBytes
		ifNil: [ freeBytes := aWorkbench environment processRunner
					freeBytesAt: aWorkbench layout root ]
]

{ #category : 'validation' }
GtLLocalBuildImageSource >> freshProblemsFor: aWorkSession [
	freeBytes := nil.
	^ super freshProblemsFor: aWorkSession
]

{ #category : 'validation' }
GtLLocalBuildImageSource >> hasFreeSpaceFor: aWorkbench [
	^ (self freeBytesFor: aWorkbench) >= self requiredFreeBytes
]

{ #category : 'validation' }
GtLLocalBuildImageSource >> hasKnownBuildVersion [
	buildVersion ifNil: [ ^ false ].
	^ (#('bleeding-edge' 'latest-release') includes: buildVersion)
		or: [ buildVersion matchesRegex: 'v\d+\.\d+\.\d+' ]
]

{ #category : 'accessing' }
GtLLocalBuildImageSource >> icebergLocation: aPathString [
	"Build from repositories cloned before (gt-installer --iceberg-location), for an unstable network."

	icebergLocation := aPathString
]

{ #category : 'initialization' }
GtLLocalBuildImageSource >> initialize [
	super initialize.
	buildVersion := 'bleeding-edge'.
	installerTag := self class defaultInstallerTag.
	openGtWorld := true.
	timeout := 45 minutes
]

{ #category : 'provisioning' }
GtLLocalBuildImageSource >> installerCommandFor: aWorkSession [
	| anInstallationDirectory theArguments |
	anInstallationDirectory := aWorkSession installation directory.
	theArguments := OrderedCollection new.
	theArguments
		add: '--workspace';
		add: anInstallationDirectory fullName;
		add: 'local-build';
		add: '--version';
		add: buildVersion.
	openGtWorld ifFalse: [ theArguments add: '--no-gt-world' ].
	anInstallationDirectory exists ifTrue: [ theArguments add: '--overwrite' ].
	icebergLocation
		ifNotNil: [ theArguments
				add: '--iceberg-location';
				add: (aWorkSession workbench layout fileAt: icebergLocation) fullName ].
	^ (GtLCommand
		executable: (self installerFileIn: aWorkSession workbench) fullName
		arguments: theArguments asArray)
		workingDirectory: aWorkSession directory;
		logFile: (self logFileOf: aWorkSession);
		yourself
]

{ #category : 'provisioning' }
GtLLocalBuildImageSource >> installerDownloadIn: aWorkbench [
	^ GtLCachedDownload
		url: (self installerUrlIn: aWorkbench)
		file: aWorkbench layout downloadsDirectory
				/ ('gt-installer-' , installerTag , '-'
						, aWorkbench environment platform installerTarget)
]

{ #category : 'provisioning' }
GtLLocalBuildImageSource >> installerFileIn: aWorkbench [
	^ installerPath
		ifNil: [ (self installerDownloadIn: aWorkbench) file ]
		ifNotNil: [ aWorkbench layout fileAt: installerPath ]
]

{ #category : 'accessing' }
GtLLocalBuildImageSource >> installerPath: aPathString [
	installerPath := aPathString
]

{ #category : 'accessing' }
GtLLocalBuildImageSource >> installerTag: aString [
	installerTag := aString
]

{ #category : 'accessing' }
GtLLocalBuildImageSource >> installerUrlIn: aWorkbench [
	^ 'https://github.com/feenkcom/gtoolkit-maestro-rs/releases/download/'
		, installerTag , '/gt-installer-'
		, aWorkbench environment platform installerTarget
]

{ #category : 'testing' }
GtLLocalBuildImageSource >> isQuickToProvision [
	^ false
]

{ #category : 'accessing' }
GtLLocalBuildImageSource >> label [
	^ 'GT local build (' , buildVersion , ')'
]

{ #category : 'progress' }
GtLLocalBuildImageSource >> lastStageOf: aWorkSession [
	^ (self stagesOf: aWorkSession)
		ifEmpty: [ 'no output' ]
		ifNotEmpty: [ :theStages | theStages last ]
]

{ #category : 'provisioning' }
GtLLocalBuildImageSource >> logFileOf: aWorkSession [
	^ aWorkSession directory / 'logs' / 'local-build.log'
]

{ #category : 'accessing' }
GtLLocalBuildImageSource >> openGtWorld: aBoolean [
	openGtWorld := aBoolean
]

{ #category : 'validation' }
GtLLocalBuildImageSource >> problemsFor: aRequest [
	| theProblems |
	theProblems := OrderedCollection new.
	self hasKnownBuildVersion
		ifFalse: [ theProblems
				add: 'unknown version to build: ' , buildVersion printString
						, ' (bleeding-edge, latest-release or vX.Y.Z)' ].
	aRequest ifNil: [ ^ theProblems asArray ].
	installerPath
		ifNotNil: [ (aRequest workbench layout fileAt: installerPath) exists
				ifFalse: [ theProblems add: 'gt-installer is missing: no file at ' , installerPath ] ].
	icebergLocation
		ifNotNil: [ (aRequest workbench layout fileAt: icebergLocation) exists
				ifFalse: [ theProblems add: 'no iceberg folder at ' , icebergLocation ] ].
	(self hasFreeSpaceFor: aRequest workbench)
		ifFalse: [ theProblems add: (self diskSpaceProblemFor: aRequest workbench) ].
	^ theProblems asArray
]

{ #category : 'spec' }
GtLLocalBuildImageSource >> readSpecParameters: aDictionary [
	buildVersion := aDictionary at: 'buildVersion' ifAbsent: [ buildVersion ].
	installerTag := aDictionary at: 'installerTag' ifAbsent: [ installerTag ].
	installerPath := aDictionary at: 'installerPath' ifAbsent: [ nil ].
	openGtWorld := aDictionary at: 'openGtWorld' ifAbsent: [ openGtWorld ].
	icebergLocation := aDictionary at: 'icebergLocation' ifAbsent: [ nil ].
	timeout := (aDictionary at: 'timeoutSeconds' ifAbsent: [ timeout asSeconds ])
			seconds
]

{ #category : 'provisioning' }
GtLLocalBuildImageSource >> recordVersionOf: aWorkSession step: aStep [
	| aVersion |
	aVersion := GtLInstallationVersion of: aWorkSession installation directory.
	aWorkSession installation
		version: (aVersion versionWith: buildVersion);
		commit: aVersion commit.
	aStep message: buildVersion , ': ' , aVersion summary
]

{ #category : 'progress' }
GtLLocalBuildImageSource >> reportStagesOf: aWorkSession on: aStep [
	| theStages aRepositoryCount |
	theStages := self stagesOf: aWorkSession.
	theStages ifEmpty: [ ^ self ].
	aRepositoryCount := (GtLInstallationVersion
			of: aWorkSession installation directory) repositoryCount.
	aStep
		message: theStages last , ' (' , aRepositoryCount printString , ' repositories cloned)'.
	aStep
		progress: theStages size
		of: (self expectedStageCount max: theStages size)
		unit: #stages
]

{ #category : 'accessing' }
GtLLocalBuildImageSource >> requiredFreeBytes [
	"The build is 1.7 GB; the seed image and app archives need room while it runs."

	^ 3 * 1024 * 1024 * 1024
]

{ #category : 'progress' }
GtLLocalBuildImageSource >> stagesOf: aWorkSession [
	"gt-installer prints one line per stage, led by an emoji ('🔨 Building Glamorous Toolkit...'), then plain lines on how to start the image."

	| aLog |
	aLog := self logFileOf: aWorkSession.
	aLog exists ifFalse: [ ^ #() ].
	^ (aLog contents lines collect: [ :each | each trimBoth ])
		select: [ :each | each notEmpty and: [ each first asInteger > 127 ] ]
]

{ #category : 'accessing' }
GtLLocalBuildImageSource >> timeout [
	^ timeout
]

{ #category : 'accessing' }
GtLLocalBuildImageSource >> timeout: aDuration [
	timeout := aDuration
]

{ #category : 'spec' }
GtLLocalBuildImageSource >> writeSpecParametersTo: aDictionary [
	aDictionary
		at: 'buildVersion' put: buildVersion;
		at: 'installerTag' put: installerTag;
		at: 'installerPath' put: installerPath;
		at: 'openGtWorld' put: openGtWorld;
		at: 'icebergLocation' put: icebergLocation;
		at: 'timeoutSeconds' put: timeout asSeconds
]
