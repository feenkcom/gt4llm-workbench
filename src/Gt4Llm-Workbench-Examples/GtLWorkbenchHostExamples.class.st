"
I test that everything the workbench runs or writes for the operating system goes through the host of its system ({{gtClass:GtLHost}}).

The host is a seam: an example puts a fake operating system in its place.

Most examples run on a client-shaped host that is not POSIX ({{gtClass:GtLExampleOtherHost}}), so that whatever still assumes macOS or Linux shows. They cover:
- a client gives the host through the workbench system, and to an agent image with {{gtMethod:GtLHost class>>#current:}}; without one it is the POSIX host of the VM ({{gtMethod:GtLWorkbenchHostExamples>>#clientSetsTheHostOfTheImage}})
- Create and a Claude launch on another host write the wrapper, the environment file, the hooks and the command line in that host's shell, and run no `/bin/` command ({{gtMethod:GtLWorkbenchHostExamples>>#createAndLaunchOnAnotherHostWriteNoPosixScript}})
- they open the host's terminal, and the workbench agent does the same
- the macOS Terminal script quotes the wrapper's path and the window's title, so a quote or a backslash in them cannot break it ({{gtMethod:GtLWorkbenchHostExamples>>#macTerminalScriptQuotesThePathAndTheTitle}})
- the host names GT's downloads and gives the id and start time of the current process wherever the workbench needs them
- the POSIX wrapper script and hook command are pinned literally, so that a change of the host classes cannot change what macOS and Linux run ({{gtMethod:GtLWorkbenchHostExamples>>#posixHostIsTheDefaultAndPinsItsWrapperAndHookCommand}})
- Windows refuses the activation and the start of an image with the host's reason, before anything starts
- the fakes stay in memory: the fake host resolves a memory path without the machine's realpath, and the fake processes make no link outside the disk

{{gtClass:GtLWorkbenchHostMatrixExamples}} runs the whole lifecycle on each system.

{{gtExample:GtLWorkbenchHostExamples>>#windowsHostRefusesTheActivation|codeExpanded=false|previewExpanded=true|previewHeight=120}}
"
Class {
	#name : 'GtLWorkbenchHostExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Model',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Model'
}

{ #category : 'examples' }
GtLWorkbenchHostExamples >> aDebianDesktopOpensItsTerminalEmulator [
	"A Debian or Ubuntu desktop names its terminal x-terminal-emulator, which takes a title with -T and the command after -e, as Debian's policy asks of every terminal it can name; with TERMINAL unset the launch opens it."

	<gtExample>
	<return: #GtLCommand>
	<gtLRequirement: 'agent-workbench/request-9.7 a stock Debian or Ubuntu desktop opens its x-terminal-emulator with the work session''s title'>
	| aTerminal aCommand |
	aTerminal := self linuxTerminalWithPrograms: #('x-terminal-emulator' 'xterm').
	aCommand := aTerminal
			commandToOpen: FileSystem memory / 'launch-1.sh'
			titled: 'My work'
			colored: nil
			in: GtLWorkbenchExamples new createdWorkSession.
	self assert: aCommand executable equals: '/usr/bin/x-terminal-emulator'.
	self
		assert: aCommand arguments asArray
		equals: #('-T' 'My work' '-e' '/bin/sh' '/launch-1.sh').
	self assert: aCommand logFile basename equals: 'terminal.log'.
	^ aCommand
]

{ #category : 'examples' }
GtLWorkbenchHostExamples >> aTerminalVariableWithArgumentsIsRefused [
	"TERMINAL names one program: the arguments a launch passes depend on it, so a value with arguments is refused with what to change, not passed over."

	<gtExample>
	<return: #GtLLinuxTerminalApplication>
	<gtLRequirement: 'agent-workbench/request-9.7 a TERMINAL that holds arguments is refused with a problem that says to name only the program'>
	| aTerminal |
	aTerminal := self linuxTerminalWithPrograms: #('kitty').
	aTerminal environment at: 'TERMINAL' put: 'kitty --single-instance'.
	self
		assert: ([ aTerminal program ] on: Error do: [ :anError | anError messageText ])
		equals: 'TERMINAL is ''kitty --single-instance'', a program with arguments: name only the program, as its path or its name'.
	^ aTerminal
]

{ #category : 'examples' }
GtLWorkbenchHostExamples >> clientSetsTheHostOfTheImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 the host is a seam: a client gives the workbench image its host through the workbench''s environment and an agent image through GtLHost class>>current: which its startup takes; without one, the host is the one of the VM, macOS or Linux, and never POSIX by default'>
	| aHost anEnvironment |
	self
		assert: (GtLHost forOSPlatform: OSPlatform current) class
		equals: GtLHost current class.
	self assert: (GtLHost current isKindOf: GtLPosixHost).
	self
		assert: GtLWorkbenchSystem new host class
		equals: GtLHost current class.
	aHost := GtLExampleOtherHost new.
	anEnvironment := GtLWorkbenchSystem new
			host: aHost;
			yourself.
	self assert: anEnvironment host == aHost.
	self
		withHost: aHost
		do: [ self assert: GtLAgentImageStartup new host == aHost.
			self assert: GtLWorkbenchSystem new host == aHost ].
	self assert: (GtLAgentImageStartup new host isKindOf: GtLPosixHost).
	^ aHost
]

{ #category : 'examples' }
GtLWorkbenchHostExamples >> createAndLaunchOnAnotherHostWriteNoPosixScript [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 a Create and a Claude launch on another host write the wrapper, the environment file, the hooks and the command line in that host''s shell, run no /bin/ command, open the host''s terminal, trust the folder under the host''s key, and write the host''s native paths into the startup script and the image''s command line'>
	| aHost aWorkbench aRequest anOperation aWorkSession theCommands aHook |
	aHost := GtLExampleOtherHost new.
	aWorkbench := self workbenchOn: aHost.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	self assert: aWorkSession status agentState equals: #working.
	theCommands := aWorkbench system host processes commands.
	self
		assert: (theCommands
				noneSatisfy: [ :each | 
					{each executable} , each arguments
						anySatisfy: [ :aWord | aWord includesSubstring: '/bin/' ] ]).
	self assert: theCommands last executable equals: 'pwsh'.
	self
		assert: (aWorkSession
				fileNamed: 'launch-' , aWorkSession agent currentRun launchId , '.ps1')
				exists.
	self assert: (self posixTextsIn: aWorkbench) isEmpty.
	aHook := ((GtLCanonicalJson
			readFile: aWorkSession agentFolder directory / '.claude' / 'settings.json')
			at: 'hooks') anyOne first.
	self
		assert: (((aHook at: 'hooks') first at: 'command') beginsWith: 'gtl-hook "').
	self
		assert: (((GtLCanonicalJson readFile: aWorkSession agentHome / '.claude.json')
				at: 'projects')
				includesKey: (aHost nativePathOf: aWorkSession agentFolder directory)).
	self
		assert: ((aWorkSession fileNamed: 'startup.st') contents
				includesSubstring: 'put: ' , GtLExampleOtherProcesses processId printString , ';').
	self
		assert: ((aWorkSession fileNamed: 'startup.st') contents
				includesSubstring: (aHost nativePathOf: (aWorkSession fileNamed: 'session.json')) printString).
	self assert: ((aHost nativePathOf: aWorkSession directory) beginsWith: 'C:\').
	self
		assert: (((aWorkbench system host processes processesOfKind: #image)
				collect: [ :each | each command executable ])
				allSatisfy: [ :each | each beginsWith: 'C:\' ]).
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchHostExamples >> downloadsAreNamedByTheHost [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 the host names GT''s downloads and the default terminal: a release asset and a local build''s installer of the workbench image''s host, unless the spec names the release''s platform; the macOS and Linux hosts name them for their system and architecture, and each has a default terminal'>
	| aWorkbench aRelease aLocalBuild aMac aLinux |
	aWorkbench := self workbenchOn: GtLExampleOtherHost new.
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
	aMac := GtLHost named: 'MacOS' architecture: 'aarch64'.
	aLinux := GtLHost named: 'Linux' architecture: 'x86_64'.
	self assert: aLinux layout releasePlatformName equals: 'Linux-x86_64'.
	self assert: aMac layout releasePlatformName equals: 'MacOS-aarch64'.
	self assert: aMac layout installerTarget equals: 'aarch64-apple-darwin'.
	self assert: aLinux layout installerTarget equals: 'x86_64-unknown-linux-gnu'.
	self
		assert: aMac defaultTerminalApplication class
		equals: GtLMacTerminalApplication.
	self
		assert: aLinux defaultTerminalApplication class
		equals: GtLLinuxTerminalApplication.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchHostExamples >> everyIdOfTheCurrentProcessComesFromTheHost [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 the workbench asks its host for the id and start time of the current process: the image its operations name in their started lines (once, when its operation environment is made), the owner of a make-once lock, the copy check that leaves this image out, and the identity the startup of an agent image records; a Create asks none'>
	| aHost aWorkbench aFlight anOperation aWorkSession aRun |
	aHost := GtLExampleOtherHost new.
	aWorkbench := self workbenchOn: aHost.
	self
		assert: (aWorkbench operationEnvironment imageRecord at: 'pid')
		equals: GtLExampleOtherProcesses processId.
	self assert: aHost pidQuestions equals: 1.
	aFlight := GtLMakeOnce
			lock: (GtLLockFile on: aWorkbench layout root / 'example.lock')
			host: aHost
			subject: 'example'.
	self
		assert: (aFlight owner at: 'pid')
		equals: GtLExampleOtherProcesses processId.
	self assert: aHost pidQuestions equals: 2.
	anOperation := aWorkbench
			create: (GtLWorkbenchExamples new requestIn: aWorkbench).
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	self assert: aHost pidQuestions equals: 2.
	self
		assert: (anOperation imageRecord at: 'startTime')
		equals: 'started on the other host'.
	self
		assert: (GtLCopyInstallationImageSource new
				freshRunningImageProblemIn: (aWorkbench layout root / 'an-installation') ensureCreateDirectory
				for: aWorkSession) isNil.
	self assert: aHost pidQuestions equals: 3.
	aRun := self
			withHost: aHost
			do: [ GtLAgentImageStartup
					forDescriptorFile: (aWorkSession
							fileNamed: GtLWorkSessionDescriptor fileName)
					portOverrides: Dictionary new
					heartbeatPeriod: 10 seconds ].
	self
		assert: aRun processIdentity pid
		equals: GtLExampleOtherProcesses processId.
	self assert: aRun processIdentity startTime equals: 'started on the other host'.
	self assert: aHost pidQuestions equals: 4.
	^ aRun
]

{ #category : 'examples' }
GtLWorkbenchHostExamples >> everyLinuxTerminalTakesTheArgumentsItDocuments [
	"The arguments that open a window running /bin/sh and the wrapper script, for every terminal a launch looks for and for one it does not know, without a colour: the title goes where each takes it, and the command after the flag each documents (x-terminal-emulator by Debian's policy)."

	<gtExample>
	<return: #Dictionary>
	<gtLRequirement: 'agent-workbench/request-9.7 on Linux each known terminal gets the arguments it documents for a title and a command to run'>
	| aTerminal aRun theArguments |
	aTerminal := GtLLinuxTerminalApplication new.
	aRun := #('/bin/sh' '/s/launch.sh').
	theArguments := Dictionary new.
	GtLLinuxTerminalApplication knownPrograms , #('foot')
		do: [ :each | 
			theArguments
				at: each
				put: (aTerminal
						argumentsFor: each
						toRun: aRun
						titled: 'T'
						colored: nil) asArray ].
	self
		assert: theArguments
		equals: {'xdg-terminal-exec' -> #('/bin/sh' '/s/launch.sh').
				'x-terminal-emulator' -> #('-T' 'T' '-e' '/bin/sh' '/s/launch.sh').
				'kitty' -> #('--title' 'T' '/bin/sh' '/s/launch.sh').
				'ghostty' -> #('--title=T' '-e' '/bin/sh' '/s/launch.sh').
				'gnome-terminal' -> #('--title' 'T' '--' '/bin/sh' '/s/launch.sh').
				'ptyxis' -> #('--new-window' '--' '/bin/sh' '/s/launch.sh').
				'kgx' -> #('--title' 'T' '--' '/bin/sh' '/s/launch.sh').
				'konsole' -> #('-e' '/bin/sh' '/s/launch.sh').
				'xfce4-terminal' -> #('-T' 'T' '-x' '/bin/sh' '/s/launch.sh').
				'xterm' -> #('-T' 'T' '-e' '/bin/sh' '/s/launch.sh').
				'foot' -> #('-e' '/bin/sh' '/s/launch.sh')} asDictionary.
	^ theArguments
]

{ #category : 'examples' }
GtLWorkbenchHostExamples >> linuxTerminalIsTheOneOfTheVariableElseTheFirstInstalled [
	"TERMINAL wins, as a name the host finds or a full path; one that is not installed is passed over. Then come the known terminals in their order, the desktop's choice first."

	<gtExample>
	<return: #GtLLinuxTerminalApplication>
	<gtLRequirement: 'agent-workbench/request-9.7 on Linux a launch opens the terminal that TERMINAL names, else the first installed one of xdg-terminal-exec, x-terminal-emulator, kitty, ghostty, gnome-terminal, ptyxis, kgx, konsole, xfce4-terminal and xterm, found by the host''s rule for programs'>
	| theNames aTerminal |
	theNames := GtLLinuxTerminalApplication knownPrograms.
	self
		assert: theNames
		equals: #('xdg-terminal-exec' 'x-terminal-emulator' 'kitty' 'ghostty' 'gnome-terminal' 'ptyxis' 'kgx' 'konsole' 'xfce4-terminal' 'xterm').
	theNames
		withIndexDo: [ :each :anIndex | 
			self
				assert: (self linuxTerminalWithPrograms: (theNames allButFirst: anIndex - 1)) program
				equals: '/usr/bin/' , each ].
	aTerminal := self linuxTerminalWithPrograms: theNames.
	aTerminal environment at: 'TERMINAL' put: 'xterm'.
	self assert: aTerminal program equals: '/usr/bin/xterm'.
	aTerminal environment at: 'TERMINAL' put: '/opt/bin/foot'.
	self assert: aTerminal program equals: '/opt/bin/foot'.
	aTerminal host withoutProgram: '/opt/bin/foot'.
	self assert: aTerminal program equals: '/usr/bin/xdg-terminal-exec'.
	^ aTerminal
]

{ #category : 'private' }
GtLWorkbenchHostExamples >> linuxTerminalWithPrograms: theNames [
	"The Linux terminal on a fake host whose PATH is /usr/bin, which has, of the known programs, only theNames; no TERMINAL is set."

	| aHost |
	aHost := GtLFakeHost on: GtLHost linux.
	aHost imagePath: '/usr/bin'.
	GtLLinuxTerminalApplication knownPrograms
		do: [ :each | (theNames includes: each) ifFalse: [ aHost withoutProgram: '/usr/bin/' , each ] ].
	^ (GtLLinuxTerminalApplication forHost: aHost)
		environment: Dictionary new;
		yourself
]

{ #category : 'examples' }
GtLWorkbenchHostExamples >> linuxTerminalsTakeTheTitleAndTheColourTheyCan [
	<gtExample>
	<return: #GtLLinuxTerminalApplication>
	<gtLRequirement: 'agent-workbench/request-9.7 on Linux kitty, ghostty and xterm open with the work session''s title and colour, kgx with its title; every terminal runs the wrapper with /bin/sh'>
	| aTerminal anAppearance aCommandLine argumentsOf |
	aTerminal := GtLLinuxTerminalApplication new.
	anAppearance := GtLWorkSessionAppearance
			named: 'blue'
			marker: '3B82F6'
			tint: 'E8F0FE'
			terminal: '0F1A33'.
	aCommandLine := #('/bin/sh' '/my work/launch-1.sh').
	argumentsOf := [ :aName :aColour | 
		aTerminal
			argumentsFor: aName
			toRun: aCommandLine
			titled: 'My work'
			colored: aColour ].
	self
		assert: (argumentsOf value: 'kitty' value: anAppearance)
		equals: #('--title' 'My work' '-o' 'background=#0F1A33') , aCommandLine.
	self
		assert: (argumentsOf value: 'kitty' value: nil)
		equals: #('--title' 'My work') , aCommandLine.
	self
		assert: (argumentsOf value: 'ghostty' value: anAppearance)
		equals: #('--title=My work' '--background=#0F1A33' '-e') , aCommandLine.
	self
		assert: (argumentsOf value: 'ghostty' value: nil)
		equals: #('--title=My work' '-e') , aCommandLine.
	self
		assert: (argumentsOf value: 'kgx' value: anAppearance)
		equals: #('--title' 'My work' '--') , aCommandLine.
	self
		assert: (argumentsOf value: 'xterm' value: anAppearance)
		equals: #('-T' 'My work' '-bg' '#0F1A33' '-fg' 'white' '-e') , aCommandLine.
	self
		assert: (argumentsOf value: 'xdg-terminal-exec' value: anAppearance)
		equals: aCommandLine.
	self
		assert: (argumentsOf value: 'foot' value: anAppearance)
		equals: #('-e') , aCommandLine.
	^ aTerminal
]

{ #category : 'examples' }
GtLWorkbenchHostExamples >> linuxWithoutATerminalSaysWhatToInstall [
	<gtExample>
	<return: #GtLLinuxTerminalApplication>
	<gtLRequirement: 'agent-workbench/request-9.7 on a Linux without a known terminal a launch fails with the programs to install and the TERMINAL variable'>
	| aTerminal |
	aTerminal := self linuxTerminalWithPrograms: #().
	self assert: aTerminal program isNil.
	self
		assert: ([ aTerminal
				commandToOpen: FileSystem memory / 'launch-1.sh'
				titled: 'My work'
				colored: nil
				in: nil ] on: Error do: [ :anError | anError messageText ])
		equals: 'no terminal found on Linux: install one of xdg-terminal-exec, x-terminal-emulator, kitty, ghostty, gnome-terminal, ptyxis, kgx, konsole, xfce4-terminal, xterm, or name yours in the TERMINAL variable'.
	^ aTerminal
]

{ #category : 'examples' }
GtLWorkbenchHostExamples >> macTerminalScriptQuotesThePathAndTheTitle [
	"The macOS Terminal runs the wrapper through an AppleScript do script: the path is quoted for sh, then the command and the window title are AppleScript strings, so a quote or a backslash in a folder name or a title cannot break the launch."

	<gtExample>
	<return: #Array>
	<gtLRequirement: 'agent-workbench/request-9.7 the macOS Terminal script quotes the wrapper''s path for sh and the command and the title for AppleScript'>
	| aFile theArguments |
	aFile := FileSystem memory / 'it''s "a" \ b' / 'launch.sh'.
	theArguments := GtLMacTerminalApplication new
			scriptLinesFor: aFile
			titled: 'Fix "the" \ bug'
			colored: nil.
	self
		assert: (theArguments at: 4)
		equals: 'set t to do script "exec /bin/sh ''/it''\\''''s \"a\" \\ b/launch.sh''"'.
	self
		assert: (theArguments at: 6)
		equals: 'set custom title of t to "Fix \"the\" \\ bug"'.
	^ theArguments
]

{ #category : 'examples' }
GtLWorkbenchHostExamples >> posixHostIsTheDefaultAndPinsItsWrapperAndHookCommand [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 the POSIX host is the default; its wrapper script and hook command are pinned literally, so that a change of the host seam cannot change what macOS and Linux run'>
	| aShell aWorkSession aRun aWrapper anEnvironmentFile aSessionPath aFolder |
	self assert: (GtLWorkbenchSystem new host isKindOf: GtLPosixHost).
	aShell := GtLHost current shell.
	self
		assert: (aShell registryHookCommandFor: 'stop' registry: '/r')
		equals: '/bin/sh -c ''f="/r/${GTL_WORKBENCH_LAUNCH_ID:-none}.stop.$(date +%s)-$$.json"; mkdir -p "/r"; cat > "$f.tmp" && mv "$f.tmp" "$f"'''.
	self assert: (aShell quoted: 'it''s') equals: '''it''\''''s'''.
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aRun := aWorkSession agent currentRun.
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
						nextPutAll: 'unset AI_AGENT CLAUDECODE CLAUDE_AGENT_SDK_VERSION CLAUDE_CODE_CHILD_SESSION CLAUDE_CODE_ENTRYPOINT CLAUDE_CODE_SESSION_ID CLAUDE_EFFORT CLAUDE_PID ENABLE_PROMPT_CACHING_1H';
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
										conversation: aWorkSession agent currentConversation
										in: aWorkSession
										continuing: false);
						lf ]).
	^ aWrapper contents
]

{ #category : 'private' }
GtLWorkbenchHostExamples >> posixTextsIn: aWorkbench [
	"The files of the workbench's root and private folder that hold a POSIX command or script."

	^ (aWorkbench layout root allChildren
		, aWorkbench system privateDirectory allChildren
		select: [ :each | 
			each isFile
				and: [ | aContents |
					aContents := each contents.
					#('/bin/' '#!' '$(' 'export ')
						anySatisfy: [ :aText | aContents includesSubstring: aText ] ] ])
		collect: [ :each | each fullName ]
]

{ #category : 'examples' }
GtLWorkbenchHostExamples >> theFakeHostResolvesAMemoryPathWithoutTheRealRealpath [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 the host of an example resolves a path in memory as it is, without the real realpath of this machine, which could answer a folder of the disk'>
	| aHost anImage |
	aHost := (GtLWorkbenchExamples new
			fakeEnvironmentWithHome: FileSystem memory / 'home') host.
	anImage := (FileSystem memory / 'workbench' / 'sessions' / 'session-0001'
			/ 'image') ensureCreateDirectory.
	self assert: (aHost files realPathOf: anImage) equals: anImage.
	self assert: aHost processes commands isEmpty.
	^ aHost files realPathOf: anImage
]

{ #category : 'examples' }
GtLWorkbenchHostExamples >> theFakeProcessesMakeNoRealLinkOutsideTheDisk [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 the fake processes of an example run the real ln only in a folder on the disk: a link of a memory installation fails, as a memory file system has no links, and nothing runs on this machine'>
	| aProcessService aResult |
	aProcessService := GtLFakeWorkbenchProcesses new.
	aResult := aProcessService
			runShort: (GtLCommand
					executable: '/bin/ln'
					arguments: #('-s' '/gtl-no-such-installations/gt-dev/pharo-local/package-cache' '/gtl-no-such-workbench/sessions/session-0001/image/package-cache')).
	self assert: aResult isSuccess not.
	self assert: aResult errorOutput equals: 'not on the disk: a memory file system has no links'.
	^ aResult
]

{ #category : 'examples' }
GtLWorkbenchHostExamples >> theWorkbenchDeclaresItsOwnIntents [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 one rule in the host refuses an intent its system has not built: <intent label> is not built for <system name> yet: it needs <capability label>; Windows refuses every intent that needs a capability, macOS and Linux none'>
	self assert: (GtLHost genericIntents includesKey: #enableWorkbench) not.
	self assert: (GtLHost workbenchIntents includesKey: #enableWorkbench).
	self assert: (GtLHost intents includesKey: #enableWorkbench).
	self
		assert: (GtLHost windows refusalFor: #enableWorkbench)
		equals: 'Enabling the workbench is not built for Windows yet: it needs replacing a file atomically'.
	^ GtLHost workbenchIntents
]

{ #category : 'examples' }
GtLWorkbenchHostExamples >> windowsHostRefusesTheActivation [
	"The lease, the descriptors, the statuses and the settings are all replaced atomically: a host that has not built that refuses the activation with its reason, before anything starts, so nothing half-works."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 enabling the workbench on a host without atomic file replacement (Windows) is refused with the host''s reason, and nothing starts: no lease, no monitor'>
	| aWorkSession aWorkbench aRefusal |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := GtLWorkbench
			root: aWorkSession workbench layout root
			system: aWorkSession system.
	aWorkbench system host: GtLHost windows.
	aRefusal := [ GtLWorkbenchActivation
			activatedThrough: (GtLWorkbenchActivation
					workbench: aWorkbench
					imageDirectory: aWorkbench layout root parent / 'workbench-image').
		nil ] on: GtLWorkbenchNotActivated do: [ :anError | anError messageText ].
	self
		assert: aRefusal
		equals: 'Enabling the workbench is not built for Windows yet: it needs replacing a file atomically'.
	self assert: aWorkbench monitor isRunning not.
	self assert: aWorkbench lease state equals: #notAcquired.
	^ aRefusal
]

{ #category : 'examples' }
GtLWorkbenchHostExamples >> windowsHostRefusesToStartAnImage [
	"An operation that starts an image is refused when its plan is made on a host that cannot start one, with the host's reason; nothing is spawned."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 an operation that starts an agent image on a host that has not built process identity, detaching and tree termination (Windows) is refused with the host''s reason, and no process is spawned'>
	| aWorkSession theProcesses aCount aStart |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	theProcesses := aWorkSession system host processes.
	aCount := theProcesses commands size.
	aWorkSession system
		host: (GtLFakeHost on: GtLHost windows processes: theProcesses).
	aStart := aWorkSession startImage.
	self assert: aStart isRefused.
	self
		assert: aStart refusalReason
		equals: 'Starting an image is not built for Windows yet: it needs process identity, detaching and tree termination'.
	self assert: theProcesses commands size equals: aCount.
	^ aStart
]

{ #category : 'private' }
GtLWorkbenchHostExamples >> withHost: aHost do: aBlock [
	"As a client sets the host of an agent image (GtLHost class>>current:); the one set before afterwards."

	| aPrevious |
	aPrevious := GtLHost classVarNamed: #Current.
	GtLHost current: aHost.
	^ aBlock ensure: [ GtLHost current: aPrevious ]
]

{ #category : 'examples' }
GtLWorkbenchHostExamples >> workbenchAgentOnAnotherHostUsesItsShell [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 the workbench agent on another host has a wrapper of that host''s shell, with the command line quoted by it, and opens in the host''s terminal'>
	| aHost aWorkbench aFolder aSpec aWrapper |
	aHost := GtLExampleOtherHost new.
	aWorkbench := self workbenchOn: aHost.
	aFolder := aWorkbench layout root fileSystem / 'home' / 'gt'
			/ 'Claude-workbench'.
	aWorkbench changeSettingAt: #workbenchAgentFolder to: aFolder fullName.
	aWorkbench workbenchMcpToolsService server: GtLExampleMcpServer new.
	aWorkbench workbenchMcpToolsService startOnPort: 8349.
	aSpec := GtLWorkbenchExamples new fakeProfile template.
	aSpec agent
		kind: (GtLExampleWorkbenchAgentKind new
				executable: 'example-agent';
				yourself).
	aWorkbench
		addProfile: (GtLWorkbenchProfile
				name: 'Fake installation + example workbench agent'
				description: 'For examples'
				template: aSpec).
	aWorkbench workbenchAgent openWithPrompt: 'Reply with READY.'.
	aWrapper := aFolder / 'launch-workbench-agent.ps1'.
	self assert: aWrapper exists.
	self
		assert: (aWrapper contents lines last
				endsWith: (aSpec agentKind
						freshCommandLineWithMcpConfiguration: aFolder / '.mcp.json'
						prompt: aFolder / 'prompt-workbench-agent.md'
						shell: aHost shell)).
	self
		assert: (#('/bin/' '#!' '$(' 'export ' '''')
				noneSatisfy: [ :each | aWrapper contents includesSubstring: each ]).
	self
		assert: aWorkbench system host processes commands last executable
		equals: 'pwsh'.
	aWorkbench workbenchMcpToolsService stop.
	^ aWrapper contents
]

{ #category : 'examples' }
GtLWorkbenchHostExamples >> workbenchAgentOpensInTheMacTerminalTitledWorkbenchAgent [
	"The texts that name the workbench agent and its server name each once: the terminal window's title, the first line of its instructions and the tools service as it prints."

	<gtExample>
	<return: #GtLCommand>
	<gtLRequirement: 'agent-workbench/client-13.1 the workbench agent opens in the macOS Terminal titled Workbench agent; its instructions open with the heading Agent Workbench'>
	| aWorkbench aFolder aCommand |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFolder := aWorkbench layout root fileSystem / 'home' / 'gt'
			/ 'Claude-workbench'.
	aWorkbench changeSettingAt: #workbenchAgentFolder to: aFolder fullName.
	aWorkbench workbenchAgent profile template agent
		terminalApplication: GtLMacTerminalApplication new.
	aWorkbench workbenchMcpToolsService server: GtLExampleMcpServer new.
	aWorkbench workbenchMcpToolsService startOnPort: 8349.
	[ aWorkbench workbenchAgent open.
	aCommand := aWorkbench system host processes commands last.
	self assert: aCommand executable equals: '/usr/bin/osascript'.
	self
		assert: (aCommand arguments includes: 'set custom title of t to "Workbench agent"').
	self
		assert: aWorkbench workbenchAgent instructions lines first
		equals: '# Agent Workbench'.
	self
		assert: aWorkbench workbenchMcpToolsService printString
		equals: 'Workbench MCP tools MCP server http://127.0.0.1:8349/' ]
		ensure: [ aWorkbench workbenchMcpToolsService stop ].
	^ aCommand
]

{ #category : 'private' }
GtLWorkbenchHostExamples >> workbenchOn: aHost [
	"A workbench in memory whose host is aHost as it is (a client's host), its processes the workbench's fake ones."

	^ GtLWorkbenchExamples new
		memoryWorkbenchAt: 'workbench'
		environment: (GtLWorkbenchExamples new
				fakeEnvironmentWithHome: (FileSystem memory / 'home') ensureCreateDirectory
				host: aHost)
]
