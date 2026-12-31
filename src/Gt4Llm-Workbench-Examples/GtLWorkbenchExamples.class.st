"
I test the basic life of a work session on fakes, from a request to Create and Stop, and I provide the fake workbench most example classes of this package start from.

My examples run on a memory file system with a fake host and fake processes ({{gtClass:GtLFakeHost}}, {{gtClass:GtLFakeWorkbenchProcesses}}): no process is started, no socket opened and no terminal opened, and operations run in the example's process unless an example gives the environment a background scheduler. They cover:
- the built-in profiles say which one New session and the quick start use, and a request gives a spec ({{gtMethod:GtLWorkbenchExamples>>#builtInProfiles}})
- a request of an existing installation names the two folders it lacks
- Create makes the folder, installation, agent folder, descriptor, image, channel and agent ({{gtMethod:GtLWorkbenchExamples>>#createdWorkSession}})
- Stop stops the agent, then the image through the control channel ({{gtMethod:GtLWorkbenchExamples>>#stoppedWorkSession}})
- a cancel stops the step's child processes, and a launch without a pid file fails with an explanation instead of running
- a running image starts a second MCP server, which its spec keeps for the next start
- the monitor reads the turns of a conversation from its transcript ({{gtMethod:GtLWorkbenchExamples>>#workSessionWithConversation}})
- the monitor shows a crashed image whose agent lives, an image that stops answering, and a broken `session.json` as a problem row
- resources not measured yet show a dash, and a second workbench image on the same root is read-only ({{gtMethod:GtLWorkbenchExamples>>#secondWorkbenchImageOnTheSameRootIsReadOnly}})

The fixtures other example classes use: {{gtMethod:GtLWorkbenchExamples>>#memoryWorkbench}} (a workbench in memory with short timeouts and the fake profile; memoryWorkbenchAt:environment: on a root and environment of the caller's), {{gtMethod:GtLWorkbenchExamples>>#fakeEnvironmentWithHome:on:}} (an environment of fakes on a system, whose fake host runs no real process; fakeEnvironmentWithHome:host: takes a host as it is), {{gtMethod:GtLWorkbenchExamples>>#fakeProfile}} and {{gtMethod:GtLWorkbenchExamples>>#secondWorkbenchImageOn:}}, and helpers such as requestIn: and writeHookRecord:of:data:. A change to them changes what many example classes see.

{{gtExample:GtLWorkbenchExamples>>#createdWorkSession|codeExpanded=false|previewExpanded=true|previewShow=#gtOverviewFor:|previewHeight=300}}
"
Class {
	#name : 'GtLWorkbenchExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Model',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Model'
}

{ #category : 'work sessions' }
GtLWorkbenchExamples >> brokenDescriptorIsAProblemRow [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-1.3 agent-workbench/rule-5 an unreadable descriptor is a problem row, not an error'>
	| aWorkbench aDirectory aRow |
	aWorkbench := self memoryWorkbench.
	aDirectory := (aWorkbench layout sessionsDirectory / 'broken-0001')
			ensureCreateDirectory.
	aDirectory / 'session.json'
		writeStreamDo: [ :aStream | aStream nextPutAll: '{"formatVersion": 2, "spec": ' ].
	aWorkbench refresh.
	aRow := aWorkbench workSessions first.
	self assert: aRow name equals: 'broken-0001'.
	self assert: aRow status state equals: GtLWorkSessionState descriptorProblem.
	self assert: (aRow status allows: #delete).
	self assert: (aRow status allows: #startImage) not.
	^ aRow
]

{ #category : 'profiles' }
GtLWorkbenchExamples >> builtInProfiles [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 built-in profiles by pragma; the first is the local build; New session and launchWorkSession start from the quick-start profile, a release'>
	| theProfiles aWorkbench |
	aWorkbench := GtLWorkbench
			root: FileSystem memory / 'workbench'
			system: (self fakeEnvironmentWithHome: FileSystem memory / 'home').
	theProfiles := aWorkbench profiles.
	self
		assert: (theProfiles collect: [ :each | each name ]) asArray
		equals: (GtLWorkbenchProfile builtIns collect: [ :each | each name ]) asArray.
	self
		assert: theProfiles first name
		equals: 'GT local build + Claude in Terminal'.
	self
		assert: (theProfiles collect: [ :each | each name ]) asSet size
		equals: theProfiles size.
	self assert: (theProfiles select: [ :each | each hasAgent ]) size >= 2.
	self
		assert: (theProfiles
				allSatisfy: [ :each | 
					(each template problemsFor: nil) isEmpty
						or: [ #(#existingInstallation #copyOfInstallation)
								includes: each template imageSource formChoice ] ]).
	self
		assert: aWorkbench newRequest profile name
		equals: 'GT release + Claude in Terminal'.
	self
		assert: aWorkbench quickStartProfile name
		equals: 'GT release + Claude in Terminal'.
	^ theProfiles
]

{ #category : 'work sessions' }
GtLWorkbenchExamples >> cancelStopsTheChildProcess [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 agent-workbench/client-3.8 cancel stops the child processes of the running step'>
	| aWorkbench anOperation aProcessService aPoller |
	aWorkbench := self memoryWorkbench.
	aProcessService := aWorkbench system host processes.
	aProcessService longBehavior: #hangs.
	aPoller := GtLConditionPoller new
			pollInterval: 20 milliSeconds;
			yourself.
	aWorkbench system
		scheduler: GtLForkingScheduler new;
		poller: aPoller.
	anOperation := aWorkbench
			create: ((GtLWorkSessionRequest
					workbench: aWorkbench
					profile: GtLWorkbenchProfile releaseWithClaudeInTerminal)
					title: 'Cancel me';
					yourself).
	[ self
		assert: (aPoller
				waitUntil: [ (aProcessService processesOfKind: #long) notEmpty ]
				timeout: 3 seconds) ] ensure: [ anOperation workSession cancel ].
	self
		assert: (aPoller
				waitUntil: [ anOperation isEnded and: [ anOperation isEndSettled ] ]
				timeout: 3 seconds).
	self assert: anOperation isCancelled.
	self assert: (aProcessService processesOfKind: #long) isEmpty.
	self assert: anOperation workSession isBusy not.
	^ anOperation
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> commandLineOf: aWorkSession [
	"The line of the current run's wrapper script that starts the agent."

	^ (aWorkSession
		fileNamed: 'launch-' , aWorkSession agent currentRun launchId , '.sh')
		contents lines detect: [ :each | each beginsWith: 'exec ' ]
]

{ #category : 'work sessions' }
GtLWorkbenchExamples >> confirmedRunOf: aKindKey in: aWorkSession [
	"Submits the plan of aWorkSession's menu item of aKindKey with the digest of that plan, as the Run of a plan shown does (GtLWorkSessionMenuItem>>#confirm:): the confirmation of a destructive kind such as Kill. Answers the operation."

	| anItem |
	anItem := aWorkSession menuItems detect: [ :each | each key = aKindKey ].
	^ anItem confirm: anItem plan
]

{ #category : 'status' }
GtLWorkbenchExamples >> crashedImageWithLiveAgent [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.1 state table: image down, agent alive'>
	| aWorkSession |
	aWorkSession := self createdWorkSession.
	aWorkSession system host processes crash: aWorkSession imageController identity.
	aWorkSession workbench monitor probeAll.
	self
		assert: aWorkSession status state
		equals: GtLWorkSessionState imageDownAgentAlive.
	self assert: (aWorkSession status allows: #stopAgent).
	self assert: (aWorkSession status allows: #startImage).
	self assert: (aWorkSession status allows: #delete) not.
	^ aWorkSession
]

{ #category : 'work sessions' }
GtLWorkbenchExamples >> createdWorkSession [
	<gtExample>
	<return: #GtLWorkSession>
	<gtLRequirement: 'agent-workbench/client-12.1 create: folder, installation, agent folder, descriptor, image, channel, agent in a terminal'>
	| aRequest anOperation aWorkSession |
	aRequest := self request.
	anOperation := aRequest workbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	self assert: aWorkSession name equals: 'session-0001'.
	self assert: (aWorkSession fileNamed: 'session.json') exists.
	self assert: aWorkSession imageController controlChannel isVerified.
	self assert: aWorkSession agent currentRun outcome kind equals: #started.
	self assert: (aWorkSession agentFolder directory / 'CLAUDE.md') exists.
	self
		assert: (aWorkSession mcpConfigurationFileOf: aWorkSession agent currentRun) exists.
	self
		assert: aWorkSession agent currentRun mcpServers serviceNames asArray
		equals: #('mcp').
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	self assert: aWorkSession status agentState equals: #working.
	^ aWorkSession
]

{ #category : 'examples - requests' }
GtLWorkbenchExamples >> existingInstallationRequestAsksForBothFolders [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-5 an existing installation and an existing agent folder are chosen in the request; until then validate names what is missing'>
	| aWorkbench aFileSystem aRequest |
	aWorkbench := self memoryWorkbench.
	aFileSystem := aWorkbench layout root fileSystem.
	aRequest := aWorkbench newRequest
			profile: (aWorkbench profiles
					detect: [ :each | each name = 'Existing installation + Claude in Terminal' ]);
			yourself.
	self
		assert: (aRequest validate collect: [ :each | each text ]) asArray
		equals: #('choose the existing installation: a folder with a .image file' 'choose the existing agent folder').
	(aFileSystem / 'images' / 'gt-dev') ensureCreateDirectory.
	aRequest imageSource: (GtLExistingInstallationImageSource path: '/images/gt-dev').
	self
		assert: (aRequest validate collect: [ :each | each text ]) asArray first
		equals: 'no .image file in /images/gt-dev'.
	(aFileSystem / 'images' / 'gt-dev' / 'GlamorousToolkit.image') ensureCreateFile.
	(aFileSystem / 'agents' / 'mine') ensureCreateDirectory.
	aRequest agentFolderPolicy: (GtLExistingAgentFolderPolicy path: '/agents/mine').
	self assert: aRequest validate isEmpty.
	^ aRequest
]

{ #category : 'agents' }
GtLWorkbenchExamples >> failedLaunch [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-9 failed launch: no pid file is a failure with an explanation, not a running agent; a failed launch keeps its outcome on its run but never becomes the current run'>
	| aRequest anOperation aWorkSession |
	aRequest := self request.
	aRequest workbench system host processes agentBehavior: #noPidFile.
	anOperation := aRequest workbench create: aRequest.
	self assert: anOperation isFailed.
	self assert: anOperation failedStep label equals: 'Wait for the agent process'.
	self assert: (anOperation summary includesSubstring: 'Automation').
	aWorkSession := anOperation workSession.
	self assert: aWorkSession agent currentRun isNil.
	self assert: aWorkSession agent latestRun outcome kind equals: #timedOut.
	self
		assert: aWorkSession agent latestRun failedStep
		equals: 'Wait for the agent process'.
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	self assert: aWorkSession status agentState equals: #launchFailed.
	self assert: (aWorkSession status allows: #continueConversation) not.
	^ anOperation
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> fakeEnvironmentWithHome: aHomeDirectory [
	^ self
		fakeEnvironmentWithHome: aHomeDirectory
		on: (GtLHost named: 'MacOS' architecture: 'aarch64')
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> fakeEnvironmentWithHome: aHomeDirectory host: aHost [
	"An environment of fakes whose host is aHost as it is: its processes service is a GtLFakeWorkbenchProcesses, which the port probe and the channel connector of the environment share. Its latest GT release is a fixed tag, never looked up."

	| theProcesses aClock aSystem |
	theProcesses := aHost processes.
	theProcesses fileSystem: aHomeDirectory fileSystem.
	aClock := GtLFakeClock new.
	aSystem := GtLWorkbenchSystem new
			portProbe: (GtLFakePortProbe processes: theProcesses);
			channelConnector: (GtLFakeChannelConnector processes: theProcesses);
			clock: aClock;
			poller: (GtLFakeConditionPoller clock: aClock);
			idGenerator: GtLSequentialIdGenerator new;
			scheduler: GtLInlineScheduler new;
			packageExporter: GtLFakePackageExporter new;
			workbenchImageGtBase: GtLWorkbenchImageGtBase unknown;
			host: aHost;
			agentHome: aHomeDirectory;
			privateDirectory: aHomeDirectory / '.gtl-private';
			inheritedEnvironment: (Dictionary new
					at: 'HOME' put: aHomeDirectory fullName;
					at: 'AWS_PROFILE' put: 'example';
					at: 'CLAUDECODE' put: '1';
					yourself);
			yourself.
	^ aSystem latestGtRelease: (GtLFakeLatestGtRelease system: aSystem)
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> fakeEnvironmentWithHome: aHomeDirectory on: aHost [
	"An environment of fakes on aHost's system: its host is a fake host (GtLFakeHost) whose processes are the workbench's fake processes (GtLFakeWorkbenchProcesses), so a step that asks the host runs no real process."

	^ self
		fakeEnvironmentWithHome: aHomeDirectory
		host: (GtLFakeHost on: aHost processes: GtLFakeWorkbenchProcesses new)
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> fakeInstallationSource [
	^ GtLBlockImageSource
		label: 'Create a fake installation'
		version: 'fake-1'
		source: '[ :aDirectory :aStep | GtLFakeWorkbenchProcesses createInstallationIn: aDirectory ]'
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> fakeProfile [
	| aSpec |
	aSpec := GtLWorkbenchProfile
			claudeInTerminalTemplateFrom: self fakeInstallationSource.
	^ GtLWorkbenchProfile
		name: 'Fake installation + Claude in Terminal'
		description: 'For examples'
		template: aSpec
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> httpEntryAt: aUrl [
	^ OrderedDictionary new
		at: 'type' put: 'http';
		at: 'url' put: aUrl;
		yourself
]

{ #category : 'examples' }
GtLWorkbenchExamples >> liveChecksLookUpTheLatestReleaseBeforeTheyRunOnIt [
	"On the latest release, the live checks look it up in their workbench first: a new workbench system knows no latest tag, and the choice would take this image's release. On another release they look nothing up; a look-up that finds no tag fails the check."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-15 the live checks that run on the latest GT release look it up first and fail when it is not found, never taking this image''s release in its place'>
	| aSaved aRelease aWorkbench aMissing aFailure |
	aSaved := GtLWorkbenchLiveExamples instVarNamed: #release.
	aRelease := GtLLatestGtReleaseExamples new
			releaseLeadingTo: (GtLLatestGtReleaseExamples new pageOf: 'v1.1.797').
	aWorkbench := self memoryWorkbenchAt: 'live' environment: aRelease system.
	aMissing := GtLLatestGtReleaseExamples new releaseLeadingTo: #neverEnds.
	[ GtLWorkbenchLiveExamples release: nil.
	GtLWorkbenchLiveExamples lookUpTheLatestReleaseIn: aWorkbench.
	self
		assert: (GtLLatestGtReleaseExamples new lookUpsOf: aRelease system)
		equals: 0.
	GtLWorkbenchLiveExamples release: GtLReleaseChoice latest.
	self
		assert: (GtLWorkbenchLiveExamples lookUpTheLatestReleaseIn: aWorkbench)
		equals: aWorkbench.
	self
		assert: (GtLWorkbenchLiveExamples releaseSource
				resolveIn: aWorkbench;
				tag)
		equals: 'v1.1.797'.
	aFailure := [ GtLWorkbenchLiveExamples
			lookUpTheLatestReleaseIn: (self memoryWorkbenchAt: 'live' environment: aMissing system).
		nil ] on: Error do: [ :anError | anError messageText ] ]
		ensure: [ GtLWorkbenchLiveExamples release: aSaved ].
	self
		assert: (aFailure
				beginsWith: 'the live checks run on the latest GT release, but its look-up found none').
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchExamples >> liveChecksPutTheirRootsUnderOneFolderADeveloperSets [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-15 the live checks (never run on CI) name no developer''s folder: their workbench roots are under GtLWorkbenchLiveExamples root, a temporary folder unless a developer sets it'>
	| aSaved aRoot theLiterals |
	aSaved := GtLWorkbenchLiveExamples instVarNamed: #root.
	aRoot := FileSystem memory / 'live'.
	[ GtLWorkbenchLiveExamples root: nil.
	self
		assert: GtLWorkbenchLiveExamples root
		equals: (FileLocator temp / 'gtl-live') asFileReference.
	GtLWorkbenchLiveExamples root: aRoot.
	self
		assert: {GtLWorkbenchLiveExamples new liveRoot.
				GtLWorkbenchAgentImageSourceLiveExamples new liveRoot.
				GtLWorkbenchImageLiveExamples new liveRoot}
		equals: {aRoot / 'workbench'.
				aRoot / 'image-sources'.
				aRoot / 'workbenchImage'} ] ensure: [ GtLWorkbenchLiveExamples root: aSaved ].
	theLiterals := {GtLWorkbenchLiveExamples.
			GtLWorkbenchAgentImageSourceLiveExamples.
			GtLWorkbenchImageLiveExamples.
			GtLWorkbenchAcpLiveExamples}
			flatCollect: [ :aClass | 
				aClass methods
					flatCollect: [ :aMethod | aMethod literals select: [ :each | each isString ] ] ].
	self
		assert: (theLiterals
				select: [ :each | 
					#('/Users/' '/home/' 'C:\Users\')
						anySatisfy: [ :aFolder | each includesSubstring: aFolder ] ]) asArray
		equals: #().
	^ theLiterals
]

{ #category : 'examples' }
GtLWorkbenchExamples >> liveChecksRunOnTheReleaseADeveloperChooses [
	"The live checks that start a release image run on the release of GtLWorkbenchLiveExamples release: this image's unless a developer chooses another, which launchWorkSession is given as the same choice. None names a tag or the oldest supported release."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-15 the live checks run on the release a developer chooses (GtLWorkbenchLiveExamples release), by default the release of the image the work runs in; none names a tag'>
	| aSaved theClasses theTagLiterals theSenders |
	aSaved := GtLWorkbenchLiveExamples instVarNamed: #release.
	[ GtLWorkbenchLiveExamples release: nil.
	self
		assert: GtLWorkbenchLiveExamples release
		equals: GtLReleaseChoice workbenchImage.
	GtLWorkbenchLiveExamples release: GtLReleaseChoice latest.
	self
		assert: {GtLWorkbenchLiveExamples workerProfile template image source choice.
				GtLWorkbenchLiveExamples new liveClaudeProfile template image source choice.
				GtLWorkbenchAcpLiveExamples new liveAcpProfile template image source choice.
				GtLReleaseChoice fromText: GtLWorkbenchLiveExamples release jsonValue}
		equals: (Array new: 4 withAll: GtLReleaseChoice latest) ]
		ensure: [ GtLWorkbenchLiveExamples release: aSaved ].
	theClasses := {GtLWorkbenchLiveExamples.
			GtLWorkbenchAgentImageSourceLiveExamples.
			GtLWorkbenchImageLiveExamples.
			GtLWorkbenchAcpLiveExamples}.
	theTagLiterals := (theClasses
			flatCollect: [ :aClass | aClass methods , aClass class methods ])
			select: [ :aMethod | 
				aMethod allLiterals
					anySatisfy: [ :each | each isString and: [ each matchesRegex: '.*v\d+\.\d+\.\d+.*' ] ] ].
	theSenders := (SystemNavigation default allReferencesTo: #oldestSupportedTag)
			select: [ :aMethod | theClasses includes: aMethod methodClass instanceSide ].
	self assert: theTagLiterals isEmpty.
	self assert: theSenders isEmpty.
	^ GtLWorkbenchLiveExamples release
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> mcpJsonWith: aName at: anEntry [
	"The contents of a .mcp.json naming one server."

	^ OrderedDictionary new
		at: 'mcpServers'
			put: (OrderedDictionary new
					at: aName put: anEntry;
					yourself);
		yourself
]

{ #category : 'workbench' }
GtLWorkbenchExamples >> memoryWorkbench [
	<gtExample>
	| aWorkbench |
	aWorkbench := self memoryWorkbenchAt: 'workbench'.
	self assert: aWorkbench workSessions isEmpty.
	self assert: aWorkbench layout root exists not.
	^ aWorkbench
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> memoryWorkbenchAt: aRootName [
	"A workbench in memory on the fake environment, whose root folder is named aRootName."

	| aFileSystem |
	aFileSystem := FileSystem memory.
	^ self
		memoryWorkbenchAt: aRootName
		environment: (self fakeEnvironmentWithHome: (aFileSystem / 'home') ensureCreateDirectory)
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> memoryWorkbenchAt: aRootName environment: anEnvironment [
	"A workbench in memory on anEnvironment, whose root folder is named aRootName, in the file system of its home."

	| aWorkbench |
	aWorkbench := GtLWorkbench
			root: anEnvironment agentHome fileSystem / aRootName
			system: anEnvironment.
	aWorkbench lepiterDatabase: LeDatabase new.
	aWorkbench settings
		at: #agentLaunchTimeout put: 1 second;
		at: #imageStartTimeout put: 2 seconds;
		at: #channelTimeout put: 300 milliSeconds;
		at: #bedrockAwsRegion put: 'eu-central-1';
		at: GtLClaudeCodeAgentKind setupTypesSettingKey put: #(#bedrock #none).
	aWorkbench addProfile: self fakeProfile.
	^ aWorkbench
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> memoryWorkbenchWithSettings: aDictionary [
	"A workbench in memory whose settings.json a user or another workbench image wrote as aDictionary before it read it."

	| aFileSystem aRoot |
	aFileSystem := FileSystem memory.
	aRoot := (aFileSystem / 'workbench') ensureCreateDirectory.
	GtLCanonicalJson write: aDictionary toFile: aRoot / 'settings.json'.
	^ GtLWorkbench
		root: aRoot
		system: (self fakeEnvironmentWithHome: (aFileSystem / 'home') ensureCreateDirectory)
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> prepareLaunchMessageOf: aWorkSession [
	"What the Prepare launch step of the latest launch said."

	^ ((aWorkSession operations
		select: [ :anOperation | anOperation steps anySatisfy: [ :each | each label = 'Prepare launch' ] ])
		last steps detect: [ :each | each label = 'Prepare launch' ]) message
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> record: thePorts in: aStoppedWorkSession [
	"The ports recorded in the spec and in session.json, as a stopped work session keeps them."

	aStoppedWorkSession spec services
		with: thePorts
		do: [ :aService :aPort | aService port: aPort ].
	aStoppedWorkSession writeDescriptor.
	self
		assert: (self recordedPortsOf: aStoppedWorkSession)
		equals: thePorts asArray.
	^ aStoppedWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> recordedPortsOf: aWorkSession [
	^ ((GtLWorkSessionDescriptor readFromDirectory: aWorkSession directory) spec
		services collect: [ :each | each port ]) asArray
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> refreshActionOf: aWorkSession [
	^ aWorkSession menuItems detect: [ :each | each key = #refreshConfiguration ]
]

{ #category : 'requests' }
GtLWorkbenchExamples >> request [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-1 request + profile give a spec snapshot'>
	| aRequest aSpec |
	aRequest := self requestIn: self memoryWorkbench.
	self assert: aRequest validate isEmpty.
	aSpec := aRequest spec.
	self assert: aSpec profileName equals: 'Fake installation + Claude in Terminal'.
	self assert: (aSpec agentKind isKindOf: GtLClaudeCodeAgentKind).
	self assert: aSpec ~~ aRequest profile template.
	^ aRequest
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> requestIn: aWorkbench [
	^ (GtLWorkSessionRequest
		workbench: aWorkbench
		profile: (aWorkbench profileNamed: 'Fake installation + Claude in Terminal'))
		title: 'Fix the debugger';
		prompt: 'Reply with the word READY and nothing else.';
		yourself
]

{ #category : 'examples' }
GtLWorkbenchExamples >> resourcesNotYetMeasuredShowADash [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.15 the Resources view shows a dash for the memory and disk of a work session not measured yet, not a blank cell'>
	| aWorkSession aView |
	aWorkSession := self createdWorkSession.
	self assert: aWorkSession resources isNil.
	aView := aWorkSession workbench gtResourcesFor: GtPhlowEmptyView new.
	self
		assert: (#('Memory' 'Disk')
				collect: [ :aTitle | 
					((aView columns detect: [ :each | each title asString = aTitle ])
						formatComputation cull: aWorkSession) asString ])
		equals: (Array new: 2 withAll: GtLWorkbench notMeasuredText).
	^ aView
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> secondWorkbenchImageOn: aWorkbench [
	"A second workbench image on the same root, as another image makes it: not activated, its catalog not scanned yet."

	^ GtLWorkbench
		root: aWorkbench layout root
		system: (aWorkbench system copy
				vmSessionId: 'vm-second';
				yourself)
]

{ #category : 'examples' }
GtLWorkbenchExamples >> secondWorkbenchImageOnTheSameRootIsReadOnly [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 several workbench images on one root: the lease holder manages, a second one is read-only'>
	| aWorkSession aFirst aSecond aScanned aCreate |
	aWorkSession := self createdWorkSession.
	aFirst := aWorkSession workbench.
	self assert: aFirst lease acquire.
	aSecond := GtLWorkbench root: aFirst layout root system: aFirst system.
	self assert: aSecond lease acquire not.
	self assert: aSecond isReadOnly.
	aSecond refresh.
	aScanned := aSecond workSessionNamed: aWorkSession name.
	self assert: aScanned headerMenuItems isEmpty.
	self assert: aScanned stopImage isRefused.
	self
		assert: (aScanned submissions lastOperation refusalReason
				includesSubstring: 'another GT image manages these work sessions').
	aCreate := aSecond
			create: ((GtLWorkSessionRequest
					workbench: aSecond
					profile: GtLWorkbenchProfile releaseWithClaudeInTerminal)
					title: 'Not here';
					yourself).
	self assert: aCreate isRefused.
	self assert: aSecond workSessions size equals: 1.
	self assert: aFirst isReadOnly not.
	self assert: aWorkSession stopAgent isDone.
	^ aSecond
]

{ #category : 'examples - operations' }
GtLWorkbenchExamples >> startedSecondMcpServer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.8 another MCP server in a running image; it is in the spec, so a restart starts it again'>
	| aWorkSession anOperation aService aDescriptor |
	aWorkSession := self createdWorkSession.
	aWorkSession system host processes
		answer: 8302
		toEvaluationsIncluding: 'startAddedServiceNamed: ''mcp-2'''.
	anOperation := aWorkSession startMcpServer.
	self assert: anOperation isDone description: [ anOperation summary ].
	aService := aWorkSession services detect: [ :each | each name = 'mcp-2' ].
	self assert: aService boundPort equals: 8302.
	self
		assert: (aWorkSession workbench portAllocator isFree: 8302 for: 'another') not.
	aDescriptor := GtLWorkSessionDescriptor
			readFromDirectory: aWorkSession directory.
	self assert: (aDescriptor spec serviceNamed: 'mcp-2') port equals: 8302.
	self
		assert: (aDescriptor spec startupSteps
				anySatisfy: [ :each | each startsService: 'mcp-2' ]).
	self assert: aWorkSession mcpService name equals: 'mcp'.
	^ aWorkSession
]

{ #category : 'work sessions' }
GtLWorkbenchExamples >> stoppedWorkSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.6 agent-workbench/client-5.1 stop agent, then stop image through the control channel'>
	| aWorkSession aProcessService aChannel |
	aWorkSession := self createdWorkSession.
	aProcessService := aWorkSession system host processes.
	aChannel := aWorkSession imageController controlChannel.
	self assert: aWorkSession stopAgent isDone.
	self assert: (aProcessService processesOfKind: #agent) isEmpty.
	self assert: aWorkSession stopImage isDone.
	self assert: (aProcessService processesOfKind: #image) isEmpty.
	self
		assert: (aChannel evaluations
				anySatisfy: [ :each | each includesSubstring: 'andQuit: true' ]).
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	self assert: aWorkSession status agentState equals: #ended.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> tableCell: aTitle of: aWorkSession [
	"The text of aWorkSession's cell in the column aTitle of the workbench Table, computed by the column itself."

	| aView |
	aView := aWorkSession workbench gtWorkSessionsFor: GtPhlowEmptyView new.
	^ ((aView columns detect: [ :each | each title asString = aTitle ])
		formatComputation cull: aWorkSession) asString
]

{ #category : 'status' }
GtLWorkbenchExamples >> unresponsiveImage [
	"The image stops answering after its Start handed it over: the process lives, the channel was lost and a new one times out. A Start whose channel never answers stops its own image instead (see GtLWorkbenchLifecycleExamples>>startHandsTheImageOverOnlyAtItsVerifiedControlChannel)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.1 state table: process alive, channel and MCP time out'>
	| aWorkSession |
	aWorkSession := self stoppedWorkSession.
	self assert: (aWorkSession submitOperation: #startImage) isDone.
	(aWorkSession system host processes processes
		detect: [ :each | each identity isSameProcessAs: aWorkSession imageController identity ])
		beHanging.
	aWorkSession imageController replaceChannelWith: nil.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status state equals: GtLWorkSessionState unresponsive.
	self assert: (aWorkSession status allows: #killImage).
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> usersFolderIn: aWorkbench files: aDictionary [
	"A user's own agent folder, projects/my-agent, with JSON files: relative path -> dictionary."

	| aFolder |
	aFolder := (aWorkbench layout root fileSystem / 'projects' / 'my-agent')
			ensureCreateDirectory.
	aDictionary
		keysAndValuesDo: [ :aPath :aJson | 
			| aFile |
			aFile := aFolder resolveString: aPath.
			aFile parent ensureCreateDirectory.
			GtLCanonicalJson write: aJson toFile: aFile ].
	^ aFolder
]

{ #category : 'agents' }
GtLWorkbenchExamples >> workSessionWithConversation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-7.4 the monitor reads the conversation''s transcript into turns'>
	| aWorkSession aTranscript |
	aWorkSession := self createdWorkSession.
	aTranscript := aWorkSession agentHome / 'transcript.jsonl'.
	aTranscript
		writeStreamDo: [ :aStream | 
			GtLClaudeTranscriptRecords new twoTurnsTheSecondRunning
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ] ].
	self
		writeHookRecord: 'sessionstart'
		of: aWorkSession
		data: (Dictionary new
				at: 'session_id' put: aWorkSession agent currentConversation conversationId;
				at: 'transcript_path' put: aTranscript fullName;
				yourself).
	aWorkSession workbench monitor tick.
	self assert: aWorkSession sessionChat turns size equals: 2.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchExamples >> writeHookRecord: anEventName of: aWorkSession data: aDictionary [
	"Writes what the hook command of the agent folder writes, under the same name."

	| aFile |
	aFile := aWorkSession workbench layout registryDirectory ensureCreateDirectory
			/ (aWorkSession agent currentRun launchId , '.' , anEventName , '.'
					, aWorkSession now asUnixTime printString , '-42.json').
	GtLCanonicalJson write: aDictionary toFile: aFile.
	^ aFile
]
