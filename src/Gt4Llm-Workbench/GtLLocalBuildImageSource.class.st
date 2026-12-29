"
I am an image source that builds a new GT image for each work session with gt-installer local-build, so each image has git repositories of its own.

My plan fragment ({{gtMethod:GtLLocalBuildImageSource>>#addProvisioningActionsTo:from:planner:}}): a guard that the disk has room for a build, the download of gt-installer of my tag into the release cache `downloads/` unless an installer path is given, the build ({{gtClass:GtLRunInstallerAction}}) and the step that records the version ({{gtClass:GtLRecordVersionAction}}). The build is a long command of its step ({{gtMethod:GtLLocalBuildImageSource>>#buildFor:step:}}): the installer's stage lines are its progress, its log is logs/local-build.log of the session folder, and a cancel or a timeout stops the installer with its children. The build version is bleeding-edge, latest-release or a tag; repositories cloned before can be reused for an unstable network ({{gtMethod:GtLLocalBuildImageSource>>#icebergLocation:}}).

The installation's version is the release number of gtoolkit.yaml with the build version, and its commit that of the gtoolkit repository ({{gtMethod:GtLLocalBuildImageSource>>#recordVersionOf:step:}}); in a Refresh or Update both are read from the repositories the swap keeps. My persisted type is localBuild; I am not quick to provision.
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

{ #category : 'provisioning' }
GtLLocalBuildImageSource >> addProvisioningActionsTo: aPlan from: aFacts planner: aPlanner [
	| aWorkbench |
	aWorkbench := aFacts target workSession workbench.
	(aPlanner
		add: (GtLCheckDiskSpaceAction
				folder: (aWorkbench locationOf: aWorkbench layout root)
				bytes: self requiredFreeBytes
				purpose: 'a local build')
		to: aPlan
		from: aFacts)
		role: #guard;
		intent: 'refuses when the disk has too little space for a build; nothing is built yet'.
	installerPath
		ifNil: [ (aPlanner
				add: (GtLDownloadAction
						url: (self installerUrlIn: aWorkbench)
						checksumUrl: (self installerUrlIn: aWorkbench) , '.sha256'
						file: (aWorkbench locationOf: (self installerFileIn: aWorkbench)))
				to: aPlan
				from: aFacts) intent: 'downloads gt-installer, or reuses it' ].
	aPlanner
		add: (GtLRunInstallerAction
				label: 'Build image (gt-installer local-build ' , buildVersion , ')'
				imageSource: self)
		to: aPlan
		from: aFacts.
	(aPlanner
		add: (GtLRecordVersionAction label: 'Record version' imageSource: self)
		to: aPlan
		from: aFacts) intent: 'records the version of the built image'
]

{ #category : 'provisioning' }
GtLLocalBuildImageSource >> buildFor: aWorkSession step: aContext [
	"A downloaded installer is made executable first: the download does not keep the mode."

	| anInstallation |
	anInstallation := aWorkSession installationIn: aContext.
	installerPath
		ifNil: [ aContext
				run: (aWorkSession system host files
						makeExecutableCommandOf: (self installerFileIn: aWorkSession workbench)) ].
	aContext
		runLongOrFail: (self installerCommandFor: aWorkSession into: anInstallation)
		exitCodeFile: aWorkSession directory / 'logs' / 'local-build.exit'
		timeout: timeout
		progress: [ self reportStagesOf: aWorkSession on: aContext ]
		failure: [ self reportStagesOf: aWorkSession on: aContext.
			'gt-installer local-build failed after: ' , (self lastStageOf: aWorkSession)
				, ' (see logs/local-build.log)' ].
	self reportStagesOf: aWorkSession on: aContext.
	(anInstallation imageFile notNil
		and: [ (anInstallation vmExecutableOn: aWorkSession system host) exists ])
		ifFalse: [ self
				error: 'gt-installer ended without an image and a VM in '
						, anInstallation directory fullName ].
	aContext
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

{ #category : 'validation' }
GtLLocalBuildImageSource >> diskSpaceProblemFor: aWorkbench [
	^ GtLCheckDiskSpaceAction
		problemOf: (self freeBytesFor: aWorkbench)
		needed: self requiredFreeBytes
		under: aWorkbench layout root
		purpose: 'a local build'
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
		ifNil: [ freeBytes := aWorkbench system host freeBytesAt: aWorkbench layout root ]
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
GtLLocalBuildImageSource >> installerCommandFor: aWorkSession into: anInstallation [
	| anInstallationDirectory theArguments |
	anInstallationDirectory := anInstallation directory.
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
GtLLocalBuildImageSource >> installerFileIn: aWorkbench [
	"The installer of my tag in the release cache (downloads/), or the one my installerPath names."

	^ installerPath
		ifNil: [ aWorkbench layout downloadsDirectory
				/ ('gt-installer-' , installerTag , '-'
						, aWorkbench system host layout installerTarget) ]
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
		, aWorkbench system host layout installerTarget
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
GtLLocalBuildImageSource >> recordVersionOf: aWorkSession step: aContext [
	"In a Refresh or Update the swap replaces the parts the new build has of those it keeps from the image it replaces (pathsKeptFromTheImageReplacedBy:of:), its git repositories: the version reads them in that image."

	| anInstallation theKept aVersion |
	anInstallation := aWorkSession installationIn: aContext.
	theKept := self pathsKeptFromTheImageReplacedBy: aContext of: aWorkSession.
	aVersion := GtLInstallationVersion of: anInstallation directory.
	theKept
		ifNotEmpty: [ aVersion readKept: theKept from: aWorkSession installation directory ].
	anInstallation
		version: (aVersion versionWith: buildVersion);
		commit: aVersion commit.
	aContext message: buildVersion , ': ' , aVersion summary
]

{ #category : 'progress' }
GtLLocalBuildImageSource >> reportStagesOf: aWorkSession on: aContext [
	| theStages aRepositoryCount |
	theStages := self stagesOf: aWorkSession.
	theStages ifEmpty: [ ^ self ].
	aRepositoryCount := (GtLInstallationVersion
			of: (aWorkSession installationIn: aContext) directory) repositoryCount.
	aContext
		message: theStages last , ' (' , aRepositoryCount printString , ' repositories cloned)'.
	aContext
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
