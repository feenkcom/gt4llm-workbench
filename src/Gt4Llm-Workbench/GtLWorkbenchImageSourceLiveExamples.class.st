"
I am the live checks of the image sources. I am not run by default (<noTest>) and never on CI: I run gt-installer local-build (about 9 minutes, 1.7 GB, downloads from GitHub), copy installations with APFS clones and start headless session images on ports 8400-8419 under liveRoot, the folder image-sources of GtLWorkbenchLiveExamples root (set it with GtLWorkbenchLiveExamples root: before running me). Operations run in background processes; an example answers at once with the operation to watch, and a protected watcher writes its progress to live-progress.txt in the root.
"
Class {
	#name : 'GtLWorkbenchImageSourceLiveExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLWorkbenchImageSourceLiveExamples >> createCopyOf: aDirectory title: aTitle [
	| aWorkbench aRequest |
	aWorkbench := self liveWorkbench.
	aRequest := self
			headlessRequestIn: aWorkbench
			profileNamed: 'Copy of an installation + Claude in Terminal'
			title: aTitle.
	aRequest useCopyOfInstallation: aDirectory fullName.
	^ self watch: (aWorkbench create: aRequest)
]

{ #category : 'examples' }
GtLWorkbenchImageSourceLiveExamples >> createCopyOfLocalBuild [
	<gtExample>
	<noTest>
	<gtLRequirement: 'agent-workbench/client-3.2 agent-workbench/client-3.11 live: a copy of the stopped local build (APFS clone, shared package cache linked), headless image started from it'>
	^ self
		createCopyOf: self liveRoot / 'sessions' / 'live-local-build-gklt' / 'image'
		title: 'Live copy'
]

{ #category : 'examples' }
GtLWorkbenchImageSourceLiveExamples >> createLocalBuild [
	<gtExample>
	<noTest>
	<gtLRequirement: 'agent-workbench/request-1.11 live: a local build through the workbench, headless image started from it'>
	| aWorkbench |
	aWorkbench := self liveWorkbench.
	^ self
		watch: (aWorkbench
				create: (self
						headlessRequestIn: aWorkbench
						profileNamed: 'GT local build + Claude in Terminal'
						title: 'Live local build'))
]

{ #category : 'examples' }
GtLWorkbenchImageSourceLiveExamples >> createLocalBuildToCancel [
	<gtExample>
	<noTest>
	<gtLRequirement: 'agent-workbench/rule-7 live: a local build cancelled while the build VM runs leaves no installer process and no child'>
	| aWorkbench |
	aWorkbench := self liveWorkbench.
	^ self
		watch: (aWorkbench
				create: (self
						headlessRequestIn: aWorkbench
						profileNamed: 'GT local build + Claude in Terminal'
						title: 'Live cancel'))
]

{ #category : 'accessing' }
GtLWorkbenchImageSourceLiveExamples >> headlessRequestIn: aWorkbench profileNamed: aName title: aTitle [
	^ (GtLWorkSessionRequest
		workbench: aWorkbench
		profile: (aWorkbench profileNamed: aName))
		title: aTitle;
		useNoAgent;
		withGtWindow: false;
		yourself
]

{ #category : 'accessing' }
GtLWorkbenchImageSourceLiveExamples >> liveRoot [
	^ GtLWorkbenchLiveExamples root / 'image-sources'
]

{ #category : 'examples' }
GtLWorkbenchImageSourceLiveExamples >> liveWorkbench [
	<gtExample>
	<noTest>
	| aWorkbench |
	aWorkbench := GtLWorkbench
			root: self liveRoot
			environment: GtLWorkbenchEnvironment new.
	aWorkbench settings
		mcpPortRange: #(8400 8409);
		controlPortRange: #(8410 8414);
		otherPortRange: #(8415 8419).
	aWorkbench saveSettings.
	aWorkbench refresh.
	^ aWorkbench
]

{ #category : 'progress' }
GtLWorkbenchImageSourceLiveExamples >> watch: anOperation [
	"A protected background watcher: writes the operation's steps to live-progress.txt every 5 seconds until it ends."

	| aFile |
	aFile := self liveRoot / 'live-progress.txt'.
	[ [ [ anOperation isEnded ]
		whileFalse: [ self write: anOperation to: aFile.
			5 seconds wait ].
	self write: anOperation to: aFile ]
		on: Error
		do: [ :anError | 
			aFile
				ensureDelete;
				writeStreamDo: [ :aStream | aStream nextPutAll: 'watcher failed: ' , anError messageText ] ] ]
		forkAt: Processor userBackgroundPriority - 10
		named: 'GtL live progress watcher'.
	^ anOperation
]

{ #category : 'progress' }
GtLWorkbenchImageSourceLiveExamples >> write: anOperation to: aFile [
	aFile ensureDelete.
	aFile
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: DateAndTime now printString;
				nextPutAll: ' ';
				nextPutAll: anOperation summary;
				lf.
			anOperation steps
				do: [ :each | 
					aStream
						nextPutAll: each stateText;
						nextPutAll: ' | ';
						nextPutAll: each label;
						nextPutAll: ' | ';
						nextPutAll: each progressText;
						nextPutAll: ' | ';
						nextPutAll: (each message ifNil: [ '' ]);
						lf ] ]
]
