"
I am the examples of the platform seam (GtLPlatform): a client sets the platform of the image; a Create, a Claude launch and the manager's own agent on a client-shaped second platform (GtLExampleOtherPlatform) write and run no POSIX script and no /bin/ command, open the platform's terminal and take every id of the current process from the platform. The POSIX platform is the default; an example pins its wrapper script and hook command literally, so that a change of the platform seam cannot change what macOS and Linux run.
"
Class {
	#name : 'GtLWorkbenchPlatformExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLWorkbenchPlatformExamples >> clientSetsThePlatformOfTheImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 the platform is a seam: a client gives the manager its platform through the workbench''s environment and a session image through GtLPlatform class>>current: which its startup run takes; without one, the platform is the one of the VM, POSIX on Unix and macOS'>
	| aPlatform anEnvironment |
	self
		assert: (GtLPlatform forOSPlatform: OSPlatform current) class
		equals: GtLPosixPlatform.
	self
		assert: GtLWorkbenchEnvironment new platform class
		equals: GtLPosixPlatform.
	aPlatform := GtLExampleOtherPlatform new.
	anEnvironment := GtLWorkbenchEnvironment new
			platform: aPlatform;
			yourself.
	self assert: anEnvironment platform == aPlatform.
	self
		withPlatform: aPlatform
		do: [ self assert: GtLStartupRun new platform == aPlatform.
			self
				assert: GtLWorkbenchEnvironment new platform class
				equals: GtLPosixPlatform ].
	self assert: GtLStartupRun new platform class equals: GtLPosixPlatform.
	^ aPlatform
]

{ #category : 'examples' }
GtLWorkbenchPlatformExamples >> createAndLaunchOnAnotherPlatformWriteNoPosixScript [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 a Create and a Claude launch on another platform write the wrapper, the environment file, the hooks and the command line in that platform''s shell, run no /bin/ command, open the platform''s terminal and trust the folder under the platform''s key'>
	| aPlatform aWorkbench aRequest anOperation aWorkSession theCommands aHook |
	aPlatform := GtLExampleOtherPlatform new.
	aWorkbench := self workbenchOn: aPlatform.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	self assert: aWorkSession status agentState equals: #working.
	theCommands := aWorkbench environment processRunner commands.
	self
		assert: (theCommands
				noneSatisfy: [ :each | 
					{each executable} , each arguments
						anySatisfy: [ :aWord | aWord includesSubstring: '/bin/' ] ]).
	self assert: theCommands last executable equals: 'pwsh'.
	self
		assert: (aWorkSession fileNamed: 'launch-' , aWorkSession currentRun launchId , '.ps1')
				exists.
	self assert: (self posixTextsIn: aWorkbench) isEmpty.
	aHook := ((GtLAtomicFile
			on: aWorkSession agentFolder directory / '.claude' / 'settings.json')
			readJson at: 'hooks') anyOne first.
	self
		assert: (((aHook at: 'hooks') first at: 'command') beginsWith: 'gtl-hook "').
	self
		assert: (((GtLAtomicFile on: aWorkSession agentHome / '.claude.json') readJson
				at: 'projects')
				includesKey: (aPlatform claudeTrustKeyFor: aWorkSession agentFolder directory)).
	self
		assert: ((aWorkSession fileNamed: 'startup.st') contents
				includesSubstring: 'put: ' , GtLExampleOtherPlatform processId printString , ';').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchPlatformExamples >> downloadsAreNamedByThePlatform [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 the platform names GT''s downloads and the default terminal: a release asset and a local build''s installer of the manager''s platform, unless the spec names the release''s platform; the POSIX platform names them for macOS and Linux and opens Terminal.app on macOS only'>
	| aWorkbench aRelease aLocalBuild aPosix |
	aWorkbench := self workbenchOn: GtLExampleOtherPlatform new.
	aRelease := GtLReleaseImageSource tag: 'v1.1.721'.
	self
		assert: (aRelease assetUrlIn: aWorkbench)
		equals: 'https://github.com/feenkcom/gtoolkit/releases/download/v1.1.721/GlamorousToolkit-Windows-x86_64-v1.1.721.zip'.
	self assert: (aRelease asSpecDictionary includesKey: 'platform') not.
	aRelease releasePlatform: 'MacOS-aarch64'.
	self
		assert: (aRelease cachedZipIn: aWorkbench) basename
		equals: 'GlamorousToolkit-MacOS-aarch64-v1.1.721.zip'.
	self assert: (aRelease asSpecDictionary at: 'platform') equals: 'MacOS-aarch64'.
	aLocalBuild := GtLLocalBuildImageSource new
			installerTag: 'v0.214.0';
			yourself.
	self
		assert: (aLocalBuild installerUrlIn: aWorkbench)
		equals: 'https://github.com/feenkcom/gtoolkit-maestro-rs/releases/download/v0.214.0/gt-installer-x86_64-pc-windows-msvc'.
	aPosix := GtLPosixPlatform new.
	self
		assert: (aPosix releasePlatformNameOf: 'Linux' architecture: 'x86_64')
		equals: 'Linux-x86_64'.
	self
		assert: (aPosix installerTargetOf: 'MacOS' architecture: 'aarch64')
		equals: 'aarch64-apple-darwin'.
	self
		assert: (aPosix installerTargetOf: 'Linux' architecture: 'x86_64')
		equals: 'x86_64-unknown-linux-gnu'.
	self
		assert: (aPosix defaultTerminalApplicationOn: 'MacOS') class
		equals: GtLMacTerminalApplication.
	self
		assert: ([ aPosix defaultTerminalApplicationOn: 'Linux' ]
				on: Error
				do: [ :anError | anError messageText ])
		equals: 'the workbench has no default terminal on Linux: give the profile a terminal application'.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchPlatformExamples >> everyIdOfTheCurrentProcessComesFromThePlatform [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 the workbench asks its platform for the id and start time of the current process: the owner of a single-flight lock, the copy check that leaves this image out, and the identity the startup run of a session image records; a Create asks none'>
	| aPlatform aWorkbench aFlight anOperation aWorkSession aRun |
	aPlatform := GtLExampleOtherPlatform new.
	aWorkbench := self workbenchOn: aPlatform.
	aFlight := GtLSingleFlight
			lock: (GtLOwnedLock on: aWorkbench layout root / 'example.lock')
			in: aWorkbench
			subject: 'example'.
	self
		assert: (aFlight owner at: 'pid')
		equals: GtLExampleOtherPlatform processId.
	self assert: aPlatform pidQuestions equals: 1.
	anOperation := aWorkbench
			create: (GtLWorkbenchExamples new requestIn: aWorkbench).
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	self assert: aPlatform pidQuestions equals: 1.
	self
		assert: (GtLCopyInstallationImageSource new
				freshRunningImageProblemIn: (aWorkbench layout root / 'an-installation') ensureCreateDirectory
				for: aWorkSession) isNil.
	self assert: aPlatform pidQuestions equals: 2.
	aRun := self
			withPlatform: aPlatform
			do: [ GtLStartupRun
					forDescriptorFile: (aWorkSession
							fileNamed: GtLWorkSessionDescriptor fileName)
					portOverrides: Dictionary new
					heartbeatPeriod: 10 seconds ].
	self assert: aRun processIdentity pid equals: GtLExampleOtherPlatform processId.
	self
		assert: aRun processIdentity startTime
		equals: 'started on the other platform'.
	self assert: aPlatform pidQuestions equals: 3.
	^ aRun
]

{ #category : 'examples' }
GtLWorkbenchPlatformExamples >> managerAgentOnAnotherPlatformUsesItsShell [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 the manager''s own agent on another platform has a wrapper of that platform''s shell, with the command line quoted by it, and opens in the platform''s terminal'>
	| aPlatform aWorkbench aFolder aSpec aWrapper |
	aPlatform := GtLExampleOtherPlatform new.
	aWorkbench := self workbenchOn: aPlatform.
	aFolder := aWorkbench layout root fileSystem / 'home' / 'gt' / 'Claude-manager'.
	aWorkbench managerAgentFolder: aFolder.
	aWorkbench managerService server: GtLExampleMcpServer new.
	aWorkbench managerService startOnPort: 8349.
	aSpec := GtLWorkbenchExamples new fakeProfile template.
	aSpec
		agentKind: (GtLExampleManagerAgentKind new
				executable: 'example-agent';
				yourself).
	aWorkbench
		addProfile: (GtLWorkbenchProfile
				name: 'Fake installation + example manager agent'
				description: 'For examples'
				template: aSpec).
	aWorkbench managerAgent openWithPrompt: 'Reply with READY.'.
	aWrapper := aFolder / 'launch-manager.ps1'.
	self assert: aWrapper exists.
	self
		assert: (aWrapper contents lines last
				endsWith: (aSpec agentKind
						freshCommandLineWithMcpConfiguration: aFolder / '.mcp.json'
						prompt: aFolder / 'prompt-manager.md'
						shell: aPlatform shell)).
	self
		assert: (#('/bin/' '#!' '$(' 'export ' '''')
				noneSatisfy: [ :each | aWrapper contents includesSubstring: each ]).
	self
		assert: aWorkbench environment processRunner commands last executable
		equals: 'pwsh'.
	aWorkbench managerService stop.
	^ aWrapper contents
]

{ #category : 'examples' }
GtLWorkbenchPlatformExamples >> posixPlatformIsTheDefaultAndPinsItsWrapperAndHookCommand [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 the POSIX platform is the default; its wrapper script and hook command are pinned literally, so that a change of the platform seam cannot change what macOS and Linux run'>
	| aShell aWorkSession aRun aWrapper anEnvironmentFile aSessionPath aFolder |
	self
		assert: GtLWorkbenchEnvironment new platform class
		equals: GtLPosixPlatform.
	aShell := GtLPlatform current shell.
	self
		assert: (aShell registryHookCommandFor: 'stop' registry: '/r')
		equals: '/bin/sh -c ''f="/r/${GTL_WORKBENCH_LAUNCH_ID:-none}.stop.$(date +%s)-$$.json"; mkdir -p "/r"; cat > "$f.tmp" && mv "$f.tmp" "$f"'''.
	self assert: (aShell quoted: 'it''s') equals: '''it''\''''s'''.
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aRun := aWorkSession currentRun.
	aWrapper := aWorkSession fileNamed: 'launch-' , aRun launchId , '.sh'.
	aSessionPath := aWorkSession directory fullName.
	aFolder := aWorkSession agentFolder directory fullName.
	anEnvironmentFile := (aWorkSession workbench privateDirectory
			/ (aWorkSession name , '-' , aRun launchId , '.env')) fullName.
	self
		assert: aWrapper contents
		equals: (String
				streamContents: [ :aStream | 
					aStream
						nextPutAll: '#!/bin/sh';
						lf;
						nextPutAll: 'cd ''' , aFolder , ''' || exit 1';
						lf;
						nextPutAll: 'unset CLAUDECODE CLAUDE_AGENT_SDK_VERSION CLAUDE_CODE_CHILD_SESSION CLAUDE_CODE_ENTRYPOINT CLAUDE_CODE_SESSION_ID';
						lf;
						nextPutAll: 'if [ -r ''' , anEnvironmentFile , ''' ]; then . ''' , anEnvironmentFile
								, '''; rm -f ''' , anEnvironmentFile
								, '''; else echo ''the agent environment file is missing'' >&2; exit 1; fi';
						lf;
						nextPutAll: 'export GTL_WORKBENCH_LAUNCH_ID=''' , aRun launchId , '''';
						lf;
						nextPutAll: 'echo $$ > ''' , aSessionPath , '/run-' , aRun launchId , '.pid''';
						lf;
						nextPutAll: 'if [ -e ''' , aSessionPath , '/cancelled-' , aRun launchId
								, ''' ]; then rm -f ''' , aSessionPath , '/run-' , aRun launchId
								, '.pid''; exit 0; fi';
						lf;
						nextPutAll: 'exec '
								, (aWorkSession spec agentKind
										commandLineFor: aRun
										conversation: aWorkSession currentConversation
										in: aWorkSession
										continuing: false);
						lf ]).
	^ aWrapper contents
]

{ #category : 'private' }
GtLWorkbenchPlatformExamples >> posixTextsIn: aWorkbench [
	"The files of the workbench's root and private folder that hold a POSIX command or script."

	^ (aWorkbench layout root allChildren
		, aWorkbench environment privateDirectory allChildren
		select: [ :each | 
			each isFile
				and: [ | aContents |
					aContents := each contents.
					#('/bin/' '#!' '$(' 'export ')
						anySatisfy: [ :aText | aContents includesSubstring: aText ] ] ])
		collect: [ :each | each fullName ]
]

{ #category : 'private' }
GtLWorkbenchPlatformExamples >> withPlatform: aPlatform do: aBlock [
	"As a client sets the platform of a session image (GtLPlatform class>>current:); the one set before afterwards."

	| aPrevious |
	aPrevious := GtLPlatform classVarNamed: #Current.
	GtLPlatform current: aPlatform.
	^ aBlock ensure: [ GtLPlatform current: aPrevious ]
]

{ #category : 'private' }
GtLWorkbenchPlatformExamples >> workbenchOn: aPlatform [
	| aWorkbench |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench environment platform: aPlatform.
	^ aWorkbench
]
