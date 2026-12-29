"
I check the image sources live: a real local build and a real copy of it, each started as a headless agent image.

My examples are marked `<noTest>`, so CI and the run tools leave them out. I run gt-installer local-build (it takes minutes and downloads from GitHub), copy an installation with APFS clones and start images without an agent, on the ports 8400-8419, in the workbench root image-sources of {{gtMethod:GtLWorkbenchLiveExamples class>>#root}} (set it with root: before running me). An example answers at once with the Create to watch, which runs in the background; a protected watcher writes its steps to live-progress.txt in that root.
- {{gtMethod:GtLWorkbenchAgentImageSourceLiveExamples>>#createLocalBuild}}: a local build through the workbench
- {{gtMethod:GtLWorkbenchAgentImageSourceLiveExamples>>#createCopyOfLocalBuild}}: a copy of that stopped local build, its package cache linked
- {{gtMethod:GtLWorkbenchAgentImageSourceLiveExamples>>#createLocalBuildToCancel}}: a local build to cancel by hand while the build VM runs, which must leave no installer process behind
"
Class {
	#name : 'GtLWorkbenchAgentImageSourceLiveExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Image',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Image'
}

{ #category : 'examples' }
GtLWorkbenchAgentImageSourceLiveExamples >> createCopyOf: aDirectory title: aTitle [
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
GtLWorkbenchAgentImageSourceLiveExamples >> createCopyOfLocalBuild [
	<gtExample>
	<noTest>
	<gtLRequirement: 'agent-workbench/client-3.2 agent-workbench/client-3.11 live: a copy of the stopped local build (APFS clone, shared package cache linked), headless image started from it'>
	^ self
		createCopyOf: self liveRoot / 'sessions' / 'live-local-build-gklt' / 'image'
		title: 'Live copy'
]

{ #category : 'examples' }
GtLWorkbenchAgentImageSourceLiveExamples >> createLocalBuild [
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
GtLWorkbenchAgentImageSourceLiveExamples >> createLocalBuildToCancel [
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
GtLWorkbenchAgentImageSourceLiveExamples >> headlessRequestIn: aWorkbench profileNamed: aName title: aTitle [
	^ (GtLWorkSessionRequest
		workbench: aWorkbench
		profile: (aWorkbench profileNamed: aName))
		title: aTitle;
		useNoAgent;
		useWindowChoice: #headless;
		yourself
]

{ #category : 'accessing' }
GtLWorkbenchAgentImageSourceLiveExamples >> liveRoot [
	^ GtLWorkbenchLiveExamples root / 'image-sources'
]

{ #category : 'examples' }
GtLWorkbenchAgentImageSourceLiveExamples >> liveWorkbench [
	<gtExample>
	<noTest>
	| aWorkbench |
	aWorkbench := GtLWorkbench root: self liveRoot system: GtLWorkbenchSystem new.
	aWorkbench settings
		at: #mcpPortRange put: #(8400 8409);
		at: #controlPortRange put: #(8410 8414);
		at: #otherPortRange put: #(8415 8419).
	aWorkbench saveSettings.
	aWorkbench refresh.
	^ aWorkbench
]

{ #category : 'progress' }
GtLWorkbenchAgentImageSourceLiveExamples >> watch: anOperation [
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
GtLWorkbenchAgentImageSourceLiveExamples >> write: anOperation to: aFile [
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
