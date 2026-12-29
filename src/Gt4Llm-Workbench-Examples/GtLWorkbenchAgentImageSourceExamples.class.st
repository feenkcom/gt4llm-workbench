"
I test the image sources that provide a work session's installation (the local build, the copy, the release), and Refresh and Update of what they made.

The examples run on a fake operating system ({{gtClass:GtLFakeWorkbenchProcesses}}, with {{gtClass:GtLFakeInstallerProgram}} for gt-installer and {{gtClass:GtLFakeCopyProgram}} for cp), on a memory file system or, where links or file modes matter, on a temporary disk folder; one stops a real process tree. They cover:
- the local build ({{gtClass:GtLLocalBuildImageSource}}) downloads the installer once, runs it with explicit arguments and shows its stages as progress ({{gtMethod:GtLWorkbenchAgentImageSourceExamples>>#localBuiltWorkSession}})
- a failed local build names the stage, and a cancel or a timeout stops the installer and its children ({{gtMethod:GtLWorkbenchAgentImageSourceExamples>>#cancelledLocalBuildStopsTheInstallerAndItsChildren}})
- the copy of an installation that does not run ({{gtClass:GtLCopyInstallationImageSource}}) follows a copy plan that is data, links the shared entries and keeps modes and links ({{gtMethod:GtLWorkbenchAgentImageSourceExamples>>#copyPlanOfALocalBuild}})
- the pre-copy hooks run before the copy, and a copy of this workbench image copies its saved files
- the release ({{gtClass:GtLReleaseImageSource}}) is downloaded once with a verified checksum and unpacked per work session ({{gtMethod:GtLWorkbenchAgentImageSourceExamples>>#releaseDownloadedOnce}})
- the problems before Create name the disk space, a missing installer, an unknown version, or a folder without an image or one that runs ({{gtMethod:GtLWorkbenchAgentImageSourceExamples>>#copyProblemsBeforeCreate}})
- Refresh and Update need a stopped work session that owns its installation, and keep the agent folder and the descriptor ({{gtMethod:GtLWorkbenchAgentImageSourceExamples>>#refreshedCopyKeepsAgentFolderAndDescriptor}})
- they provision `image.new` and swap it in, and Update starts the image again ({{gtMethod:GtLWorkbenchAgentImageSourceExamples>>#updatedCopyStartsTheImageAgain}})

{{gtExample:GtLWorkbenchAgentImageSourceExamples>>#localBuiltWorkSession|codeExpanded=false|previewExpanded=true|previewHeight=250}}
"
Class {
	#name : 'GtLWorkbenchAgentImageSourceExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Image',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Image'
}

{ #category : 'copy' }
GtLWorkbenchAgentImageSourceExamples >> aCopyKeepsModesAndLinks [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.1 agent-workbench/client-3.2 a copy of an installation on disk keeps the file modes and copies a link as a link'>
	| aDirectory anExamples aWorkbench aSource aRequest anOperation anInstallation theFacts |
	aDirectory := (FileLocator temp / ('gtl-copy-' , UUID new asString36))
			asFileReference ensureCreateDirectory.
	anExamples := self.
	[ aWorkbench := anExamples diskWorkbenchIn: aDirectory.
	aSource := anExamples
			sourceInstallationAt: (aDirectory / 'gt-dev') ensureCreateDirectory.
	aSource fileSystem store
		gtlSymlink: 'Shared-1.mcz'
		at: (aSource / 'pharo-local' / 'package-cache' / 'Latest.mcz') fullName.
	aRequest := anExamples copyRequestIn: aWorkbench from: aSource.
	aRequest draftSpec imageSource plan: (GtLCopyPlan plainGt linked: #()).
	anOperation := aWorkbench create: aRequest.
	anInstallation := anOperation workSession installation.
	theFacts := {anOperation isDone.
			(anInstallation vmExecutableOn: GtLHost macOS) isSymlink.
			(anInstallation vmExecutableOn: GtLHost macOS) permissions ownerExecute.
			(anInstallation directory / 'pharo-local' / 'package-cache' / 'Latest.mcz')
				isSymlink.
			(anInstallation directory / 'pharo-local' / 'package-cache' / 'Latest.mcz')
				contents}.
	anOperation isDone
		ifTrue: [ self assert: anOperation workSession shutdown isDone.
			self assert: anOperation workSession delete isDone ] ]
		ensure: [ GtLSafeDeletion new deleteTree: aDirectory ].
	self
		assert: theFacts
		equals: {true.
				false.
				true.
				true.
				'a shared package'}.
	^ anOperation
]

{ #category : 'local build' }
GtLWorkbenchAgentImageSourceExamples >> buildStepOf: anOperation [
	^ anOperation steps detect: [ :each | each label beginsWith: 'Build image' ]
]

{ #category : 'local build' }
GtLWorkbenchAgentImageSourceExamples >> cancelledLocalBuildStopsTheInstallerAndItsChildren [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 the step shows the installer stage; cancel stops the installer and its children (the build VM) and ends as cancelled, even though the stopped wrapper writes exit code 143, and leaves no exit file; the half-built folder (seed image and VM already there) is Incomplete, not Stopped'>
	| aWorkbench aProcessService aPoller anOperation aBuildStep anInstallation anExitFile |
	aWorkbench := self memoryWorkbenchWithInstaller: #hangs.
	aProcessService := aWorkbench system host processes.
	aPoller := GtLConditionPoller new
			pollInterval: 20 milliSeconds;
			yourself.
	aWorkbench system
		scheduler: GtLForkingScheduler new;
		poller: aPoller.
	anOperation := aWorkbench create: (self localBuildRequestIn: aWorkbench).
	self
		assert: (aPoller
				waitUntil: [ anOperation steps anySatisfy: [ :each | each label beginsWith: 'Build image' ] ]
				timeout: self conditionTimeout).
	aBuildStep := self buildStepOf: anOperation.
	[ self
		assert: (aPoller
				waitUntil: [ aBuildStep message notNil
						and: [ (aBuildStep message includesSubstring: 'Building Glamorous Toolkit')
								and: [ (aProcessService processesOfKind: #buildVm) size = 1
										and: [ aBuildStep progressText = '7 / 10 stages' ] ] ] ]
				timeout: self conditionTimeout).
	self assert: aBuildStep progressText equals: '7 / 10 stages' ]
		ensure: [ anOperation workSession cancel ].
	anExitFile := anOperation workSession directory / 'logs' / 'local-build.exit'.
	self
		assert: (aPoller
				waitUntil: [ anOperation isEnded
						and: [ (aProcessService processesOfKind: #long) isEmpty
								and: [ (aProcessService processesOfKind: #buildVm) isEmpty
										and: [ anExitFile exists not and: [ anOperation workSession latestProbe notNil ] ] ] ] ]
				timeout: self conditionTimeout).
	self assert: anOperation isCancelled description: [ anOperation summary ].
	anInstallation := anOperation workSession installation.
	self assert: anInstallation imageFile notNil.
	self assert: (anInstallation vmExecutableOn: GtLHost macOS) exists.
	self assert: (anInstallation isCompleteOn: GtLHost macOS) not.
	self
		assert: anOperation workSession status state
		equals: GtLWorkSessionState incomplete.
	^ anOperation
]

{ #category : 'local build' }
GtLWorkbenchAgentImageSourceExamples >> conditionTimeout [
	"Only a bound for a condition that never holds: the examples wait for the condition, so a loaded image passes more slowly instead of failing."

	^ 60 seconds
]

{ #category : 'copy' }
GtLWorkbenchAgentImageSourceExamples >> copiedWorkSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.1 agent-workbench/client-3.7 a work session from an APFS clone of an installation that is not running; its repositories are its own; the version of the copy is recorded'>
	| aWorkbench anOperation aWorkSession aCopyStep anInstallation aSource |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anOperation := aWorkbench create: (self memoryCopyRequestIn: aWorkbench).
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	aSource := aWorkbench layout root fileSystem / 'installations' / 'gt-dev'.
	aCopyStep := anOperation steps
			detect: [ :each | each label beginsWith: 'Copy files' ].
	self
		assert: aCopyStep message
		equals: 'copied from this source into '
				, anOperation workSession installation directory fullName.
	self
		assert: (aWorkbench system host processes commands
				select: [ :each | each executable = '/bin/cp' and: [ each arguments first = '-c' ] ])
				size
		equals: 1.
	anInstallation := aWorkSession installation.
	self assert: (anInstallation isCompleteOn: GtLHost macOS).
	self assert: (anInstallation directory / 'install.log') exists not.
	self assert: (anInstallation directory / 'seed-image.zip') exists not.
	self
		assert: (anInstallation directory / 'pharo-local' / 'iceberg' / 'feenkcom' / 'gtoolkit'
				/ '.git' / 'HEAD') exists.
	anInstallation directory / 'GlamorousToolkit.changes'
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				nextPutAll: ' and of the copy' ].
	self
		assert: (aSource / 'GlamorousToolkit.changes') contents
		equals: 'changes of the source image'.
	self assert: anInstallation buildKind equals: 'copy'.
	self assert: anInstallation version equals: 'v1.1.725'.
	self
		assert: anInstallation commit
		equals: '265cc59a5f4a9684d57829696917fb00f124cc12'.
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	^ aWorkSession
]

{ #category : 'copy' }
GtLWorkbenchAgentImageSourceExamples >> copyLinksSharedEntriesOnDisk [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.2 agent-workbench/client-3.4 agent-workbench/client-3.10 linked entries are links, per-file-linked entries are folders of file links, the repositories are a real copy; deleting the work session removes the links, never their targets'>
	| aDirectory aWorkbench aSource aRequest anOperation anInstallation aLinkStep theFacts |
	aDirectory := (FileLocator temp / ('gtl-copy-' , UUID new asString36))
			asFileReference ensureCreateDirectory.
	[ aWorkbench := self diskWorkbenchIn: aDirectory.
	aSource := self
			sourceInstallationAt: (aDirectory / 'gt-dev') ensureCreateDirectory.
	aRequest := self copyRequestIn: aWorkbench from: aSource.
	aRequest draftSpec imageSource
		plan: (GtLCopyPlan plainGt perFileLinked: #('GlamorousToolkit.app')).
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	anInstallation := anOperation workSession installation.
	aLinkStep := anOperation steps
			detect: [ :each | each label = 'Link shared entries' ].
	self assert: aLinkStep message equals: '1 linked, 1 files linked one by one'.
	self
		assert: (anInstallation directory / 'pharo-local' / 'package-cache') isSymlink.
	self
		assert: (anInstallation directory / 'pharo-local' / 'package-cache' / 'Shared-1.mcz')
				contents
		equals: 'a shared package'.
	self assert: (anInstallation directory / 'GlamorousToolkit.app') isSymlink not.
	self assert: (anInstallation vmExecutableOn: GtLHost macOS) isSymlink.
	self
		assert: (anInstallation directory / 'pharo-local' / 'iceberg') isSymlink not.
	self assert: (anInstallation directory / 'pharo-local') isSymlink not.
	self assert: anOperation workSession shutdown isDone.
	self assert: anOperation workSession delete isDone.
	self assert: anInstallation directory exists not.
	theFacts := {(aSource / 'pharo-local' / 'package-cache' / 'Shared-1.mcz')
				exists.
			(aSource / 'GlamorousToolkit.app' / 'Contents' / 'MacOS'
				/ 'GlamorousToolkit-cli') exists} ]
		ensure: [ GtLSafeDeletion new deleteTree: aDirectory ].
	self assert: theFacts equals: #(true true).
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchAgentImageSourceExamples >> copyOfTheWorkbenchImageCopiesItsSavedFiles [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.11 agent-workbench/request-1.11 "copy current" is a copy of the workbench image''s saved files, with a caption that says so; its folder is recognised by resolved paths, never by strings; its own VM is no running image that refuses the copy, another VM is'>
	| aFolder aWorkbench aRequest aSource aProcessService aDirectory theTexts theProblems |
	aFolder := FileLocator imageDirectory asFileReference.
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkSessionRequest
			workbench: aWorkbench
			profile: (aWorkbench profileNamed: 'Copy of an installation + Claude in Terminal').
	aRequest useCopyOfInstallation: aFolder fullName , '/.'.
	theTexts := (aRequest validate collect: [ :each | each text ]) asArray.
	self
		assert: (theTexts
				noneSatisfy: [ :each | each includesSubstring: 'running workbench image' ]).
	self
		assert: (aRequest draftSpec imageSource formCaption
				includesSubstring: 'last saved files').
	aSource := GtLCopyInstallationImageSource new.
	self
		assert: {aSource isWorkbenchImageFolder: aFolder fullName , '/.'.
				aSource isWorkbenchImageFolder: aFolder fullName , '/../' , aFolder basename.
				aSource isWorkbenchImageFolder: aFolder parent fullName , aFolder basename}
		equals: {true.
				true.
				false}.
	aProcessService := aWorkbench system host processes.
	aDirectory := GtLFakeWorkbenchProcesses
			createInstallationIn: (aWorkbench layout root / 'gt-current') ensureCreateDirectory.
	theProblems := OrderedCollection new.
	{GtLHost current processes currentProcessId.
		nil}
		do: [ :aPid | 
			| aProcess |
			aProcess := aProcessService
					newProcess: #image
					command: (GtLCommand
							executable: 'GlamorousToolkit-cli'
							arguments: {(aDirectory / 'GlamorousToolkit.image') fullName}).
			aPid ifNotNil: [ aProcess identity pid: aPid ].
			theProblems
				add: (aSource
						freshRunningImageProblemIn: aDirectory
						with: aProcessService
						exceptPid: GtLHost current processes currentProcessId) ].
	self assert: theProblems first isNil.
	self assert: (theProblems last includesSubstring: 'an image runs from').
	^ aRequest
]

{ #category : 'copy' }
GtLWorkbenchAgentImageSourceExamples >> copyPlanOfALocalBuild [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.5 the copy plan is data: repositories copied, the package cache linked, logs and installer leftovers skipped; pharo-local/lepiter is copied because every image rewrites its properties at start'>
	| aSource theEntries |
	aSource := self
			sourceInstallationAt: (FileSystem memory / 'gt-dev') ensureCreateDirectory.
	theEntries := GtLCopyPlan plainGt entriesFrom: aSource.
	self
		assert: (theEntries collect: [ :each | each printString ]) asArray
		equals: #('copy GlamorousToolkit.app' 'copy GlamorousToolkit.changes' 'copy GlamorousToolkit.image' 'copy gtoolkit.yaml' 'copy pharo-local/iceberg' 'copy pharo-local/lepiter' 'link pharo-local/package-cache').
	self
		assert: (GtLCopyPlan plainGt specCopy entriesFrom: aSource) size
		equals: theEntries size.
	^ theEntries
]

{ #category : 'examples - copy' }
GtLWorkbenchAgentImageSourceExamples >> copyProblemsBeforeCreate [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-5 agent-workbench/client-3.11 a copy needs a chosen folder with a .image file that no workbench image runs; the problems show before Create and Create is refused without a folder'>
	| aWorkbench aRequest aSource theTexts anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkSessionRequest
			workbench: aWorkbench
			profile: (aWorkbench profileNamed: 'Copy of an installation + Claude in Terminal').
	self
		assert: (aRequest validate collect: [ :each | each text ]) asArray
		equals: #('choose the installation to copy: a folder with a .image file').
	aSource := (aWorkbench layout root fileSystem / 'installations' / 'empty')
			ensureCreateDirectory.
	aRequest useCopyOfInstallation: aSource fullName.
	self
		assert: (aRequest validate collect: [ :each | each text ]) asArray
		equals: #('no .image file in /installations/empty').
	aSource := self
			sourceInstallationAt: (aWorkbench layout root fileSystem / 'installations' / 'gt-dev')
					ensureCreateDirectory.
	aSource / 'workbench.lock'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'held' ].
	aRequest useCopyOfInstallation: aSource fullName.
	theTexts := (aRequest validate collect: [ :each | each text ]) asArray.
	self
		assert: theTexts
		equals: #('an image may run from /installations/gt-dev (it has a workbench.lock): copy an installation that is not running').
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isRefused.
	self assert: aWorkbench layout sessionsDirectory exists not.
	^ aRequest
]

{ #category : 'copy' }
GtLWorkbenchAgentImageSourceExamples >> copyRequestIn: aWorkbench from: aDirectory [
	| aRequest |
	aRequest := (GtLWorkSessionRequest
			workbench: aWorkbench
			profile: (aWorkbench profileNamed: 'Copy of an installation + Claude in Terminal'))
			title: 'Copied';
			prompt: 'Reply with the word READY and nothing else.';
			yourself.
	aRequest useCopyOfInstallation: aDirectory fullName.
	^ aRequest
]

{ #category : 'copy' }
GtLWorkbenchAgentImageSourceExamples >> diskWorkbenchIn: aDirectory [
	| aWorkbench |
	aWorkbench := GtLWorkbench
			root: aDirectory / 'workbench'
			system: (GtLWorkbenchExamples new
					fakeEnvironmentWithHome: (aDirectory / 'home') ensureCreateDirectory).
	aWorkbench settings
		at: #agentLaunchTimeout put: 1 second;
		at: #imageStartTimeout put: 2 seconds;
		at: #channelTimeout put: 300 milliSeconds;
		at: #bedrockAwsRegion put: 'eu-central-1'.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchAgentImageSourceExamples >> editedLocalBuildVersionKeepsTheProfileParameters [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 editing the version of a local build keeps the other parameters of the profile''s local build source (world, installer path, iceberg location, timeout)'>
	| aRequest theParameters |
	aRequest := GtLWorkbenchExamples new request.
	aRequest
		imageSource: ((GtLLocalBuildImageSource buildVersion: 'v1.1.700')
				openGtWorld: false;
				installerPath: '/opt/gt-installer';
				icebergLocation: '/opt/iceberg';
				timeout: 10 minutes;
				yourself).
	aRequest useLocalBuild: 'v1.1.725'.
	theParameters := aRequest draftSpec imageSource asSpecDictionary.
	self
		assert: (#('buildVersion' 'openGtWorld' 'installerPath' 'icebergLocation' 'timeoutSeconds')
				collect: [ :each | theParameters at: each ])
		equals: {'v1.1.725'.
				false.
				'/opt/gt-installer'.
				'/opt/iceberg'.
				600}.
	^ aRequest
]

{ #category : 'local build' }
GtLWorkbenchAgentImageSourceExamples >> failedLocalBuildNamesTheInstallerStage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.8 a failed local build is Incomplete with the failed step and the installer stage it failed after'>
	| aWorkbench anOperation |
	aWorkbench := self memoryWorkbenchWithInstaller: #fails.
	anOperation := aWorkbench create: (self localBuildRequestIn: aWorkbench).
	self assert: anOperation isFailed.
	self assert: (anOperation failedStep label beginsWith: 'Build image').
	self
		assert: anOperation reason
		equals: 'gt-installer local-build failed after: 🔨 Building Glamorous Toolkit... with exit code 1 (see logs/local-build.log)'.
	self assert: anOperation failureStack notEmpty.
	self
		assert: anOperation workSession status state
		equals: GtLWorkSessionState incomplete.
	self
		assert: (aWorkbench system host processes processesOfKind: #buildVm) isEmpty.
	^ anOperation
]

{ #category : 'form' }
GtLWorkbenchAgentImageSourceExamples >> imageSourcesWorkBeforeTheChoice [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-5 of: label, problemsFor: and the form texts of every image source, copy plan and pre-copy hook work on a fresh instance, before the user chooses'>
	| theStrategies |
	theStrategies := (GtLImageSource allSubclasses collect: [ :each | each new ])
			, {GtLCopyPlan new.
					GtLBlockPreCopyHook new}.
	theStrategies
		do: [ :each | 
			self assert: each label isString.
			self assert: (each problemsFor: nil) isCollection ].
	(theStrategies select: [ :each | each isKindOf: GtLImageSource ])
		do: [ :each | 
			self assert: each formChoice isSymbol.
			self assert: each formText isString.
			self assert: each formCaption isString ].
	self
		assert: (GtLCopyInstallationImageSource new problemsFor: nil) asArray
		equals: #('choose the installation to copy: a folder with a .image file').
	self
		assert: ((GtLImageSource formChoices collect: [ :each | each key ])
				allSatisfy: [ :aChoice | 
					theStrategies
						anySatisfy: [ :each | (each isKindOf: GtLImageSource) and: [ each formChoice = aChoice ] ] ]).
	^ theStrategies
]

{ #category : 'local build' }
GtLWorkbenchAgentImageSourceExamples >> localBuildProblemsBeforeCreate [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-5 agent-workbench/request-1.11 disk space, a missing installer and an unknown version are problems before Create; Create is refused and makes no folder'>
	| aWorkbench aRequest theTexts anOperation |
	aWorkbench := self memoryWorkbenchWithInstaller: #builds.
	aWorkbench system host freeBytes: 1024 * 1024 * 1024.
	aRequest := self localBuildRequestIn: aWorkbench.
	aRequest draftSpec imageSource
		buildVersion: 'v1.2';
		installerPath: '/opt/gt/gt-installer'.
	theTexts := aRequest validate collect: [ :each | each text ].
	self
		assert: theTexts asArray
		equals: {'unknown version to build: ''v1.2'' (bleeding-edge, latest-release or vX.Y.Z)'.
				'gt-installer is missing: no file at /opt/gt/gt-installer'.
				'not enough disk space for a local build: 1024 MB free under /workbench, 3072 MB needed'}.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isRefused.
	self assert: aWorkbench layout sessionsDirectory exists not.
	^ aRequest
]

{ #category : 'local build' }
GtLWorkbenchAgentImageSourceExamples >> localBuildRequestIn: aWorkbench [
	^ (GtLWorkSessionRequest
		workbench: aWorkbench
		profile: (aWorkbench profileNamed: 'GT local build + Claude in Terminal'))
		title: 'Own repositories';
		prompt: 'Reply with the word READY and nothing else.';
		yourself
]

{ #category : 'local build' }
GtLWorkbenchAgentImageSourceExamples >> localBuiltWorkSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 agent-workbench/client-14.2 local build: installer downloaded once, run with explicit arguments, stage progress, build kind + version + commit recorded'>
	| aWorkbench anOperation aWorkSession aBuildStep anInstallerCommand anInstallation |
	aWorkbench := self memoryWorkbenchWithInstaller: #builds.
	anOperation := aWorkbench create: (self localBuildRequestIn: aWorkbench).
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	self
		assert: aWorkbench system host processes downloadProgram urls asArray
		equals: #('https://github.com/feenkcom/gtoolkit-maestro-rs/releases/download/v0.214.0/gt-installer-aarch64-apple-darwin.sha256' 'https://github.com/feenkcom/gtoolkit-maestro-rs/releases/download/v0.214.0/gt-installer-aarch64-apple-darwin').
	anInstallerCommand := aWorkbench system host processes commands
			detect: [ :each | each arguments includes: 'local-build' ].
	self
		assert: anInstallerCommand arguments
		equals: {'--workspace'.
				aWorkSession installation directory fullName.
				'local-build'.
				'--version'.
				'bleeding-edge'}.
	self
		assert: anInstallerCommand executable
		equals: (aWorkbench layout downloadsDirectory
				/ 'gt-installer-v0.214.0-aarch64-apple-darwin') fullName.
	aBuildStep := self buildStepOf: anOperation.
	self assert: aBuildStep fraction equals: 1.
	self assert: aBuildStep progressText equals: '10 / 10 stages'.
	self
		assert: aBuildStep message
		equals: '🔨 Setting up GtWorld... (3 repositories cloned)'.
	anInstallation := aWorkSession installation.
	self assert: anInstallation buildKind equals: 'local build'.
	self assert: anInstallation version equals: 'v1.1.725 (bleeding-edge)'.
	self
		assert: anInstallation commit
		equals: '265cc59a5f4a9684d57829696917fb00f124cc12'.
	self
		assert: ((aWorkSession fileNamed: 'session.json') contents
				includesSubstring: '"commit" : "265cc59a5f4a9684d57829696917fb00f124cc12"').
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	^ aWorkSession
]

{ #category : 'copy' }
GtLWorkbenchAgentImageSourceExamples >> memoryCopyRequestIn: aWorkbench [
	"A memory file system has no links: this plan copies everything it does not skip."

	| aSource aRequest |
	aSource := self
			sourceInstallationAt: (aWorkbench layout root fileSystem / 'installations' / 'gt-dev')
					ensureCreateDirectory.
	aRequest := self copyRequestIn: aWorkbench from: aSource.
	aRequest draftSpec imageSource plan: (GtLCopyPlan plainGt linked: #()).
	^ aRequest
]

{ #category : 'local build' }
GtLWorkbenchAgentImageSourceExamples >> memoryWorkbenchWithInstaller: aBehavior [
	| aWorkbench |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench system host processes
		addProgram: (GtLFakeInstallerProgram behavior: aBehavior).
	^ aWorkbench
]

{ #category : 'examples - copy' }
GtLWorkbenchAgentImageSourceExamples >> preCopyHookRunsBeforeTheCopy [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.6 hooks: a client strategy adds a step that runs before the copy and sees the source directory; the hook is kept in the spec'>
	| aWorkbench aRequest aHook anOperation theLabels aHookStep aSpec aReadSource |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := self memoryCopyRequestIn: aWorkbench.
	aHook := GtLBlockPreCopyHook
			label: 'Check the source repositories'
			source: '[ :aSourceDirectory :aStep | aStep message: (aSourceDirectory / ''pharo-local'' / ''iceberg'') children size printString , '' owners of repositories in '' , aSourceDirectory basename ]'.
	aRequest draftSpec imageSource addPreCopyHook: aHook.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	theLabels := anOperation steps collect: [ :each | each label ].
	self
		assert: (theLabels indexOf: 'Check the source repositories') + 1
		equals: (theLabels indexOf: 'Plan the copy').
	aHookStep := anOperation steps
			detect: [ :each | each label = 'Check the source repositories' ].
	self assert: aHookStep message equals: '1 owners of repositories in gt-dev'.
	aSpec := anOperation workSession spec.
	aReadSource := (GtLWorkSessionSpec fromDictionary: aSpec asDictionary)
			imageSource.
	self assert: aReadSource preCopyHooks size equals: 1.
	self
		assert: aReadSource preCopyHooks first label
		equals: 'Check the source repositories'.
	^ anOperation
]

{ #category : 'examples - refresh' }
GtLWorkbenchAgentImageSourceExamples >> refreshNeedsAStoppedOwnedInstallation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.9 Refresh is refused unless the work session is Stopped, and the refusal names the state it needs; it is not offered for an installation the session only uses (existing installation, in place), which is never deleted'>
	| aWorkbench aRunning aRequest aSource aWorkSession anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRunning := (aWorkbench create: (self memoryCopyRequestIn: aWorkbench))
			workSession.
	anOperation := aRunning refreshImage.
	self assert: anOperation isRefused.
	self assert: (anOperation refusalReason includesSubstring: 'needs Stopped').
	self assert: (aRunning installation isCompleteOn: GtLHost macOS).
	aSource := aWorkbench layout root fileSystem / 'installations' / 'gt-dev'.
	aRequest := (self copyRequestIn: aWorkbench from: aSource)
			title: 'Uses';
			yourself.
	aRequest useExistingInstallation: aSource fullName.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	self assert: aWorkSession shutdown isDone.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	self
		assert: (aWorkSession status allowedOperations
				includesAny: #(#refreshImage #updateImage)) not.
	anOperation := aWorkSession refreshImage.
	self assert: anOperation isRefused.
	self
		assert: (anOperation refusalReason includesSubstring: 'only uses its installation').
	self assert: aWorkSession updateImage isRefused.
	self assert: (aSource / 'GlamorousToolkit.image') exists.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	^ anOperation
]

{ #category : 'examples - refresh' }
GtLWorkbenchAgentImageSourceExamples >> refreshedCopyKeepsAgentFolderAndDescriptor [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.9 allows Refresh image, the image-side files of a stopped work session are provisioned into image.new and swapped in (copy again, relink) after the session''s own work is carried; its agent folder, conversations and descriptor id are kept; the image is not started'>
	| aWorkbench aWorkSession anId theConversationCount anAgentDirectory anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self stoppedCopyIn: aWorkbench.
	anId := aWorkSession descriptorFile descriptor id.
	theConversationCount := aWorkSession agent conversations size.
	anAgentDirectory := aWorkSession agentFolder directory.
	anOperation := aWorkSession refreshImage.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (anOperation steps collect: [ :each | each label ]) asArray
		equals: #('Check the image can be replaced' 'Begin provisioning image.new' 'Plan the copy' 'Copy files (APFS clone where possible)' 'Link shared entries' 'Record version' 'Carry the session''s own work' 'Swap in the new image').
	self
		assert: aWorkSession installation directory
		equals: aWorkSession directory / 'image'.
	self assert: (aWorkSession directory / 'image.new') exists not.
	self
		assert: (aWorkSession installation directory / 'GlamorousToolkit.changes') contents
		equals: 'changes of the source image, updated'.
	self assert: (aWorkSession installation isCompleteOn: GtLHost macOS).
	self assert: aWorkbench layout trashDirectory children isEmpty.
	self assert: anAgentDirectory exists.
	self assert: aWorkSession agentFolder directory equals: anAgentDirectory.
	self assert: aWorkSession agent conversations size equals: theConversationCount.
	self assert: theConversationCount equals: 1.
	self
		assert: (GtLWorkSessionDescriptor readFromDirectory: aWorkSession directory) id
		equals: anId.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	^ anOperation
]

{ #category : 'image sources' }
GtLWorkbenchAgentImageSourceExamples >> releaseDownloadedOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 agent-workbench/rule-15 release source: cached download with a verified checksum, unpacked per session'>
	| aWorkbench aProfile theOperations aDownloader aDownloadStep |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aProfile := GtLWorkbenchProfile releaseWithClaudeInTerminal.
	theOperations := #('First' 'Second')
			collect: [ :aTitle | 
				aWorkbench
					create: ((GtLWorkSessionRequest workbench: aWorkbench profile: aProfile)
							title: aTitle;
							yourself) ].
	self assert: (theOperations allSatisfy: [ :each | each isDone ]).
	aDownloader := aWorkbench system host processes downloadProgram.
	self
		assert: aDownloader urls asArray
		equals: {((GtLReleaseImageSource tag: 'v1.1.721') assetUrlIn: aWorkbench) , '.sha256'.
				(GtLReleaseImageSource tag: 'v1.1.721') assetUrlIn: aWorkbench}.
	aDownloadStep := theOperations first steps
			detect: [ :each | each label beginsWith: 'Download' ].
	self assert: (aDownloadStep message beginsWith: 'verified ').
	self
		assert: (theOperations second steps
				detect: [ :each | each label beginsWith: 'Download' ]) state
		equals: #skipped.
	self
		assert: (theOperations
				collect: [ :each | each workSession installation isCompleteOn: GtLHost macOS ])
				asArray
		equals: #(true true).
	^ theOperations
]

{ #category : 'copy' }
GtLWorkbenchAgentImageSourceExamples >> sourceInstallationAt: aDirectory [
	"A local build as gt-installer leaves it: image, VM, yaml, cloned repositories, a package cache, the Lepiter properties, logs and installer leftovers."

	| anInstaller |
	anInstaller := GtLFakeInstallerProgram behavior: #builds.
	anInstaller buildIn: aDirectory.
	anInstaller cloneRepositoriesIn: aDirectory.
	aDirectory / 'GlamorousToolkit.changes'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'changes of the source image' ].
	(aDirectory / 'pharo-local' / 'package-cache') ensureCreateDirectory.
	aDirectory / 'pharo-local' / 'package-cache' / 'Shared-1.mcz'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'a shared package' ].
	(aDirectory / 'pharo-local' / 'lepiter') ensureCreateDirectory.
	aDirectory / 'pharo-local' / 'lepiter' / 'logical-database.properties'
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: '{ "primaryDatabaseUrl" : "file:///%7Bdocuments%7D/lepiter/default" }' ].
	aDirectory / 'install.log'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'installer log' ].
	aDirectory / 'seed-image.zip'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'seed' ].
	^ aDirectory
]

{ #category : 'examples - local build' }
GtLWorkbenchAgentImageSourceExamples >> stageCountFollowsTheGtWorldOption [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-14.2 agent-workbench/request-9.8 live: gt-installer prints 10 stage lines with the GT world and 9 with --no-gt-world; the build progress counts against the right total'>
	| theTexts |
	theTexts := #(true false)
			collect: [ :aBoolean | 
				| aWorkbench aRequest anOperation |
				aWorkbench := self memoryWorkbenchWithInstaller: #fails.
				aRequest := self localBuildRequestIn: aWorkbench.
				aRequest draftSpec imageSource openGtWorld: aBoolean.
				anOperation := aWorkbench create: aRequest.
				self assert: anOperation isFailed.
				(self buildStepOf: anOperation) progressText ].
	self assert: theTexts asArray equals: #('7 / 10 stages' '7 / 9 stages').
	^ theTexts
]

{ #category : 'examples - refresh' }
GtLWorkbenchAgentImageSourceExamples >> stoppedCopyIn: aWorkbench [
	"A copied work session after Shut down; the agent image wrote to its changes file and the source moved on."

	| aWorkSession aSource |
	aWorkSession := (aWorkbench create: (self memoryCopyRequestIn: aWorkbench))
			workSession.
	self assert: aWorkSession shutdown isDone.
	aWorkSession installation directory / 'GlamorousToolkit.changes'
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				nextPutAll: ' and of the session' ].
	aSource := aWorkbench layout root fileSystem / 'installations' / 'gt-dev'.
	aSource / 'GlamorousToolkit.changes'
		writeStreamDo: [ :aStream | 
			aStream
				setToEnd;
				nextPutAll: ', updated' ].
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	^ aWorkSession
]

{ #category : 'local build' }
GtLWorkbenchAgentImageSourceExamples >> terminatedLongCommandLeavesNoGrandchildren [
	"The tree is taken by the identity of the command this example started; the cleanup sends KILL only by the identities of that tree, so a member that ended is never signalled, whoever has its pid now."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 stopping a long command stops its whole process tree (an installer''s git and build VM), with real processes'>
	| aProcessService aDirectory anIdentity theTree |
	aProcessService := GtLHost current processes.
	aDirectory := (FileLocator temp / ('gtl-tree-' , UUID new asString36))
			ensureCreateDirectory.
	theTree := #().
	[ anIdentity := aProcessService
			startLong: (GtLCommand
					executable: '/bin/sh'
					arguments: #('-c' '/bin/sleep 61 & /bin/sleep 62'))
			exitCodeFile: aDirectory / 'tree.exit'.
	(GtLConditionPoller new
		pollInterval: 20 milliSeconds;
		waitUntil: [ (aProcessService
					descendantsOf: anIdentity pid
					in: aProcessService processListing) size >= 3 ]
			timeout: 3 seconds)
		ifFalse: [ self error: 'the shells did not start their sleeps' ].
	theTree := aProcessService treeOf: anIdentity.
	self assert: theTree size >= 4.
	aProcessService
		terminate: anIdentity
		poller: (GtLConditionPoller new
				pollInterval: 20 milliSeconds;
				yourself)
		timeout: 2 seconds.
	self
		assert: (GtLConditionPoller new
				pollInterval: 20 milliSeconds;
				waitUntil: [ theTree noneSatisfy: [ :each | each isAliveIn: aProcessService ] ]
					timeout: 2 seconds) ]
		ensure: [ theTree do: [ :each | aProcessService signal: 'KILL' identity: each ].
			aDirectory ensureDeleteAll ].
	^ theTree
]

{ #category : 'copy' }
GtLWorkbenchAgentImageSourceExamples >> theSourcesMarkerIsNoEntryOfTheCopyPlan [
	"A copy holds its own marker and never copies its source's, so the copy plan neither lists nor counts it: a copy of a copy plans the entries a copy of the installation plans."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.5 the copy plan lists the entries a copy copies or links, without the folder marker of its source'>
	| aSource theEntries |
	aSource := self
			sourceInstallationAt: (FileSystem memory / 'gt-dev') ensureCreateDirectory.
	aSource / GtLFolderMarker fileName
		writeStreamDo: [ :aStream | aStream nextPutAll: '{}' ].
	theEntries := GtLCopyPlan plainGt entriesFrom: aSource.
	self
		assert: (theEntries collect: [ :each | each relativePath ]) asArray
		equals: #('GlamorousToolkit.app' 'GlamorousToolkit.changes' 'GlamorousToolkit.image' 'gtoolkit.yaml' 'pharo-local/iceberg' 'pharo-local/lepiter' 'pharo-local/package-cache').
	^ theEntries
]

{ #category : 'local build' }
GtLWorkbenchAgentImageSourceExamples >> timedOutLocalBuildStopsTheInstaller [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 a step that fails stops the children it still owns (a hanging installer and its build VM), not only cancel'>
	| aWorkbench aRequest anOperation aProcessService |
	aWorkbench := self memoryWorkbenchWithInstaller: #hangs.
	aProcessService := aWorkbench system host processes.
	aRequest := self localBuildRequestIn: aWorkbench.
	aRequest draftSpec imageSource timeout: 1 minute.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isFailed.
	self assert: (anOperation reason includesSubstring: 'did not end within').
	self assert: (aProcessService processesOfKind: #long) isEmpty.
	self assert: (aProcessService processesOfKind: #buildVm) isEmpty.
	^ anOperation
]

{ #category : 'examples - refresh' }
GtLWorkbenchAgentImageSourceExamples >> updatedCopyStartsTheImageAgain [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.4 Update image = refresh, the session''s own work carried before the swap, the image started again; the agent is not relaunched'>
	| aWorkbench aWorkSession anOperation theLabels |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self stoppedCopyIn: aWorkbench.
	anOperation := aWorkSession updateImage.
	self assert: anOperation isDone description: [ anOperation summary ].
	theLabels := (anOperation steps collect: [ :each | each label ]) asArray.
	self
		assert: (theLabels copyFrom: 1 to: 2)
		equals: #('Check the image can be replaced' 'Begin provisioning image.new').
	self
		assert: (theLabels indexOf: 'Carry the session''s own work')
				< (theLabels indexOf: 'Swap in the new image').
	self
		assert: (theLabels indexOf: 'Swap in the new image')
				< (theLabels indexOf: 'Start image').
	self assert: (theLabels includes: 'Connect control channel').
	self assert: (theLabels includes: 'Open terminal') not.
	self
		assert: (aWorkSession installation directory / 'GlamorousToolkit.changes') contents
		equals: 'changes of the source image, updated'.
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	self assert: aWorkSession status agentState equals: #ended.
	^ anOperation
]
