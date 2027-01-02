"
I show what the host ({{gtClass:GtLHost}}) and its services do on each system: what a system builds and refuses, how it renders one intent as its own command, and how processes and files are read and changed.

The main scenarios: one rule refuses what a system has not built ({{gtMethod:GtLHostExamples>>#windowsRefusesEveryIntentWithItsCapability}}); an unknown system is never POSIX ({{gtMethod:GtLHostExamples>>#unknownSystemIsNeverTreatedAsPosix}}); each system renders an intent as its own command ({{gtMethod:GtLHostExamples>>#eachHostRendersTheSameIntentAsItsOwnCommand}}); a read-only host refuses every change ({{gtMethod:GtLHostExamples>>#aReadOnlyHostRefusesEveryChange}}); a reused pid is another process ({{gtMethod:GtLHostExamples>>#aReusedPidIsAnotherProcess}}); a detached process has a process group of its own and inherits no descriptor ({{gtMethod:GtLHostExamples>>#aDetachedProcessHasAProcessGroupOfItsOwn}}); a process that only holds an image file is no image process ({{gtMethod:GtLHostExamples>>#spotlightHoldingANewImageIsNoImageProcess}}). Others cover deletes, resource keys, checksums, shell quoting and Linux's /proc.

Linux and Windows run on fake hosts ({{gtClass:GtLFakeHost}}), with a Linux /proc in a memory file system; what only a real system does runs on this machine's host in temporary folders, and returns early where that host is not POSIX.

{{gtExample:GtLHostExamples>>#windowsRefusesEveryIntentWithItsCapability|codeExpanded=false|previewExpanded=true|previewHeight=300}}
"
Class {
	#name : 'GtLHostExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Host-Examples-Host',
	#package : 'Gt4Llm-Host-Examples',
	#tag : 'Host'
}

{ #category : 'examples' }
GtLHostExamples >> aCaptureThatTimesOutStopsItsChild [
	"The child is a sleep of about 5 s with an argument of its own: the example only reads which processes run it, and signals none of them, since a process found by its arguments is not provably this example's; a child that the capture did not stop ends by itself."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 a captured command that does not end within its timeout answers nil, and its child is stopped by identity through the host: no process of it is left running (on the real host)'>
	| aProcesses anArgument aLine aResult theLeft |
	aProcesses := GtLHost current processes.
	(aProcesses isKindOf: GtLPosixProcesses) ifFalse: [ ^ aProcesses ].
	anArgument := '5.' , (100 + 800 atRandom) printString.
	aLine := '/bin/sleep ' , anArgument.
	aResult := aProcesses
			runCapturing: (GtLCommand executable: '/bin/sleep' arguments: {anArgument})
			timeout: 200 milliSeconds.
	self assert: aResult isNil.
	theLeft := self
			pidsRunning: aLine
			in: aProcesses
			within: 3 seconds.
	self assert: theLeft isEmpty.
	^ theLeft
]

{ #category : 'examples' }
GtLHostExamples >> aDanglingLinkKeepsItsKeyWhenItsTargetComes [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 a folder reached through a link whose target does not exist yet has the key it will have once the target exists: the link is followed, on a disk temp folder'>
	| aFolder aLink aBefore anAfter |
	aFolder := (FileLocator temp / ('gtl-key-' , UUID new asString36)) asFileReference ensureCreateDirectory.
	^ [ aLink := aFolder / 'dangling'.
	aFolder fileSystem store gtlSymlink: (aFolder / 'nowhere') fullName at: aLink fullName.
	self assert: aLink isSymlink.
	self assert: aLink exists not.
	aBefore := GtLHost macOS canonicalKeyOf: aLink / 'gt-1'.
	(aFolder / 'nowhere') ensureCreateDirectory.
	anAfter := GtLHost macOS canonicalKeyOf: aLink / 'gt-1'.
	self assert: aBefore equals: anAfter.
	self assert: (anAfter endsWith: '/nowhere/gt-1').
	anAfter ] ensure: [ aFolder ensureDeleteAll ]
]

{ #category : 'examples' }
GtLHostExamples >> aDeleteOfADanglingLinkRemovesTheLink [
	"The host's delete of a tree whose root is a link to nothing removes the link, so a file can be renamed to that path afterwards: a link that names a missing folder does not exist when it is followed, yet it is there. On a disk temp folder."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 the host''s delete of a tree removes a dangling link at its root as a link'>
	| aFolder aLink aCount |
	aFolder := (FileLocator temp / ('gtl-dangling-' , UUID new asString36))
			asFileReference ensureCreateDirectory.
	^ [ aLink := aFolder / 'dangling'.
	aFolder fileSystem store
		gtlSymlink: (aFolder / 'nowhere') fullName
		at: aLink fullName.
	self assert: aLink isSymlink.
	aCount := (GtLHost current deleteTree: aLink) count.
	self assert: aCount equals: 1.
	self assert: aLink isSymlink not.
	self
		assert: (aFolder children collect: [ :each | each basename ]) asArray
		equals: #().
	aCount ] ensure: [ aFolder ensureDeleteAll ]
]

{ #category : 'examples' }
GtLHostExamples >> aDeleteOfAFolderAProcessRefillsSaysSo [
	"Its entries go before a folder: a folder that has entries again when the system refuses to remove it was refilled by a process that still writes into it, and the text says so, not that a file is locked. Here the refill comes with the delete of the folder, on a memory file system."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 a refused delete of a folder that a process refills says that a process still writes into it'>
	| aFolder aText |
	aFolder := FileSystem memory root / 'refilled'.
	aFolder ensureCreateDirectory.
	aText := [ GtLSafeDeletion new
			remove: aFolder
			by: [ (aFolder / 'written meanwhile') ensureCreateFile.
				aFolder delete ].
		nil ] on: Error do: [ :anError | anError return: anError messageText ].
	self
		assert: aText
		equals: 'could not delete /refilled: it has entries again: a process still writes into it'.
	^ aText
]

{ #category : 'examples' }
GtLHostExamples >> aDeleteTheSystemRefusesSaysWhy [
	"A delete the system refuses (here a file in a folder that is not writable, on a disk temp folder) names the file and why it can be refused, never Pharo's 'Check the file is not open'."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 a delete the system refuses names the file and says that the system refused it'>
	| aFolder aFile aText |
	Smalltalk os isWindows ifTrue: [ ^ nil ].
	aFolder := (FileLocator temp / ('gtl-refused-' , UUID new asString36))
			asFileReference ensureCreateDirectory.
	aFile := aFolder / 'locked.txt'.
	aFile writeStreamDo: [ :aStream | aStream nextPutAll: 'kept' ].
	^ [ aFolder fileSystem store file: aFolder path posixPermissions: 8r555.
	aText := [ GtLHost current deleteTree: aFile.
		nil ] on: Error do: [ :anError | anError return: anError messageText ].
	self
		assert: aText
		equals: 'could not delete ' , aFile fullName
				, ': the system refused it (permission denied: the file is locked, its folder is not writable, or the volume is read-only)'.
	self assert: aFile exists.
	aText ]
		ensure: [ aFolder fileSystem store file: aFolder path posixPermissions: 8r755.
			aFolder ensureDeleteAll ]
]

{ #category : 'examples' }
GtLHostExamples >> aDetachedProcessHasAProcessGroupOfItsOwn [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-11 a detached process is not in the process group of the image that started it, so a Ctrl-C or a hangup of the terminal that started GT does not reach it: a session of its own through setsid on Linux, a process group of its own through the shell''s job control on macOS (on the real host, with /bin/sh)'>
	| aProcesses theLines aResult |
	aProcesses := GtLHost current processes.
	(aProcesses isKindOf: GtLPosixProcesses) ifFalse: [ ^ aProcesses ].
	theLines := self linesOfADetachedProcessWithShell: '/bin/sh'.
	aResult := aProcesses
			query: (GtLCommand
					executable: aProcesses psExecutable
					arguments: {'-o'.
							'pgid='.
							'-p'.
							aProcesses currentProcessId printString}).
	self assert: aResult isSuccess.
	self assert: theLines notEmpty.
	self assert: theLines last ~= aResult output trimBoth.
	^ theLines
]

{ #category : 'examples' }
GtLHostExamples >> aDetachedProcessStartsUnderDash [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-11 a detached start runs under dash, /bin/sh of Debian and Ubuntu, as under bash: the process runs, and it inherits none of the image''s descriptors above 2 (the real detached line under /bin/dash, where it is installed)'>
	| aProcesses theLines |
	aProcesses := GtLHost current processes.
	((aProcesses isKindOf: GtLPosixProcesses)
		and: [ '/bin/dash' asFileReference exists ]) ifFalse: [ ^ aProcesses ].
	theLines := self linesOfADetachedProcessWithShell: '/bin/dash'.
	self assert: theLines notEmpty.
	self
		assert: ((theLines allButLast collect: [ :each | each asNumber ]) first: 3)
		equals: #(0 1 2).
	self assert: theLines size - 1 <= 5.
	^ theLines
]

{ #category : 'examples' }
GtLHostExamples >> aFailedLoginShellReadIsTriedAgainLater [
	"A login shell that prints no PATH (its profile failed, or it did not end within 10 seconds) is not run again at once; after timeToRetryAfterAFailure (five minutes) the next look-up runs it again, here with a retry time of none."

	<gtExample>
	<return: #GtLProgramSearch>
	<gtLRequirement: 'agent-workbench/request-9.7 a failed read of the login shell''s PATH is tried again after a while, not only at the next start of the image'>
	| aProcesses aHost aSearch |
	aProcesses := GtLFakeProcesses new.
	aHost := GtLFakeHost on: GtLHost linux processes: aProcesses.
	aHost loginShell: '/bin/zsh'.
	aHost withoutProgram: '/bin/ps'.
	aSearch := aHost programSearch.
	self assert: aSearch timeToRetryAfterAFailure equals: 5 minutes.
	self assert: (aHost programNamed: 'ps' usually: '/bin/ps') equals: '/bin/ps'.
	self assert: (aHost programNamed: 'ps' usually: '/bin/ps') equals: '/bin/ps'.
	self assert: aProcesses commands size equals: 1.
	aSearch timeToRetryAfterAFailure: 0 seconds.
	aProcesses
		output: GtLProgramSearch pathMarker , '/opt/bin'
		ofProgram: '/bin/zsh'.
	self
		assert: (aHost programNamed: 'ps' usually: '/bin/ps')
		equals: '/opt/bin/ps'.
	self
		assert: (aHost programNamed: 'ps' usually: '/bin/ps')
		equals: '/opt/bin/ps'.
	self assert: aProcesses commands size equals: 2.
	^ aSearch
]

{ #category : 'examples' }
GtLHostExamples >> aFakeHostPlaysTheCloneOfEntriesIntoAFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 the fake host plays the files service''s clone of entries into a folder as cp -R does: each entry is copied under its own name'>
	| aHost aSource aTarget anExit |
	aHost := GtLFakeHost
			on: GtLHost macOS
			processes: (GtLFakeProcesses new
					playFileCommands;
					yourself).
	aSource := aHost fileSystem root / 'gt-1'.
	(aSource / 'bin') ensureCreateDirectory.
	aSource / 'bin' / 'vm'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'the vm' ].
	aTarget := (aHost fileSystem root / 'gt-1-copy') ensureCreateDirectory.
	anExit := aHost fileSystem root / 'clone.exit'.
	aHost
		startLong: (aHost files cloneCommandOfEntries: {aSource / 'bin'} into: aTarget)
		exitCodeFile: anExit.
	self assert: anExit contents equals: '0'.
	self assert: (aTarget / 'bin' / 'vm') contents equals: 'the vm'.
	^ aTarget
]

{ #category : 'examples' }
GtLHostExamples >> aFakeHostShowsItsCallsItsMemoryFilesAndItsProcesses [
	<gtExample>
	<return: #GtLFakeHost>
	| aHost aLocation |
	aHost := GtLFakeHost on: GtLHost macOS.
	aLocation := self location: 'images' path: 'gt-1/color.json'.
	aHost
		writeJson: (Dictionary new
				at: 'value' put: 'blue';
				yourself)
		to: aLocation.
	aHost exists: aLocation.
	aHost processes add: 'mds' arguments: '/usr/libexec/mds -x'.
	self
		assert: (aHost calls collect: [ :each | each at: 'kind' ]) asArray
		equals: #('change' 'read').
	self
		assert: ((aHost filesIn: aHost fileSystem root) collect: [ :each | each basename ])
				asArray
		equals: #('downloads' 'images' 'journals' 'logs' 'sessions').
	self
		assert: (aHost processes argumentLineOf: aHost processes processes first)
		equals: '/usr/libexec/mds -x'.
	#(#gtCallsFor: #gtFilesFor: #gtProcessesFor: #gtSummaryFor: #gtCapabilitiesFor:)
		do: [ :aSelector | self assertView: aSelector of: aHost ].
	#(#gtProcessesFor: #gtCommandsFor:)
		do: [ :aSelector | self assertView: aSelector of: aHost processes ].
	^ aHost
]

{ #category : 'examples' }
GtLHostExamples >> aFileOpenedDuringASpawnDoesNotLeakIntoTheDetachedProcess [
	"A process above the spawner's priority wakes while the detached line is made and opens files: they are opened before the image's descriptors are marked close-on-exec, and nothing runs between the marking and the spawn, so the child (ls of its own /dev/fd, which opens one or two descriptors itself) gets only stdin, stdout and stderr. On the real host."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-11 an agent image inherits none of the workbench image''s open descriptors, also of a file another process opened while the spawn ran'>
	| aProcesses aWoken aRelease theFiles theStreams aLog aCommand theDescriptors |
	aProcesses := GtLHost current processes.
	(aProcesses isKindOf: GtLPosixProcesses) ifFalse: [ ^ aProcesses ].
	aWoken := Semaphore new.
	aRelease := Semaphore new.
	theFiles := (1 to: 4)
			collect: [ :each | FileReference newTempFilePrefix: 'gtl-opened-' suffix: '.txt' ].
	theStreams := OrderedCollection new.
	[ aWoken wait.
	theFiles do: [ :each | theStreams add: each writeStream ].
	aRelease wait ]
		forkAt: Processor activePriority + 1
		named: 'GtL example opener'.
	aLog := FileReference newTempFilePrefix: 'gtl-descriptors-' suffix: '.txt'.
	aCommand := (GtLExampleSignallingCommand
			executable: '/bin/ls'
			arguments: #('/dev/fd'))
			readSignal: aWoken;
			logFile: aLog;
			yourself.
	[ aProcesses spawnDetached: aCommand.
	self assert: theStreams size equals: theFiles size.
	40
		timesRepeat: [ (aLog exists and: [ aLog contents lines size > 2 ])
				ifFalse: [ (Delay forMilliseconds: 50) wait ] ].
	theDescriptors := (aLog contents lines collect: [ :each | each asNumber ])
			asSortedCollection asArray ]
		ensure: [ aRelease signal.
			theStreams do: [ :each | each close ].
			theFiles do: [ :each | each ensureDelete ].
			aLog ensureDelete ].
	self assert: (theDescriptors first: 3) equals: #(0 1 2).
	self
		assert: theDescriptors size <= 5
		description: [ theDescriptors printString ].
	^ theDescriptors
]

{ #category : 'examples' }
GtLHostExamples >> aFolderOfRootIsTrustedInASandboxThatHidesRoot [
	"Each case is the owner of a folder, the uid of the unmapped accounts (nil outside a sandbox), whether root's folders may be there (the system's temporary folder and those above it) and whether the folder is trusted by the account 1000."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-27 in a user namespace that hides root (a Linux sandbox such as bubblewrap) a folder shown with the uid of the unmapped accounts holds secret values only where root''s folders are, the system''s temporary folder and those above it; a folder of another account, in /tmp or elsewhere, and that uid outside a sandbox, are other accounts'>
	| aStore anUnmappedId theCases theFolders |
	Smalltalk os isWindows ifTrue: [ ^ nil ].
	aStore := FileSystem disk store.
	self
		assert: (aStore
				gtlUnmappedUserIdOf: '         0          0 4294967295' , String lf
				overflow: 65534)
		equals: nil.
	self assert: (aStore gtlUnmappedUserIdOf: '' overflow: 65534) equals: nil.
	anUnmappedId := aStore
			gtlUnmappedUserIdOf: '      1000       1000          1' , String lf
			overflow: 65534.
	self assert: anUnmappedId equals: 65534.
	theFolders := aStore gtlFoldersThatMayBelongToRoot.
	self assert: (theFolders includes: Path root).
	self
		assert: (theFolders
				includes: (aStore gtlRealPathOf: FileLocator temp asFileReference path)).
	theCases := {{'/tmp'.
				65534.
				anUnmappedId.
				true.
				true}.
			{'the root folder'.
				65534.
				anUnmappedId.
				true.
				true}.
			{'made by another account in /tmp'.
				65534.
				anUnmappedId.
				false.
				false}.
			{'a home of another account'.
				65534.
				anUnmappedId.
				false.
				false}.
			{'of another account that has a number'.
				1001.
				anUnmappedId.
				true.
				false}.
			{'of nobody, outside a sandbox'.
				65534.
				nil.
				true.
				false}.
			{'of this account in /tmp'.
				1000.
				anUnmappedId.
				false.
				true}.
			{'of root in /tmp, outside a sandbox'.
				0.
				nil.
				false.
				true}}.
	theCases
		do: [ :each | 
			self
				assert: each first
						-> (aStore
								gtlIsOwner: each second
								trustedBy: 1000
								unmapped: each third
								mayBelongToRoot: each fourth)
				equals: each first -> each fifth ].
	^ theCases
]

{ #category : 'examples' }
GtLHostExamples >> aLaunchedAgentInheritsNoVariableOfTheAgentHarness [
	<gtExample>
	<return: #Array>
	<gtLRequirement: 'agent-workbench/request-12.1 an agent the workbench launches inherits none of the variables Claude Code sets for the processes it starts, when the workbench image itself runs under Claude Code: CLAUDECODE, AI_AGENT, CLAUDE_PID and those beginning with CLAUDE_CODE_ or CLAUDE_AGENT_SDK, and CLAUDE_EFFORT and ENABLE_PROMPT_CACHING_1H only under a Claude Code session (one of the variables that name Claude Code, also through the Claude Agent SDK; AI_AGENT alone is not one), since a person may export them; a variable a person sets to configure Claude Code, such as CLAUDE_CONFIG_DIR, and any other stay'>
	| theNames |
	theNames := GtLCommand
			harnessVariablesIn: (Dictionary new
					at: 'PATH' put: '/usr/bin';
					at: 'CLAUDE_CONFIG_DIR' put: '/home/.claude-work';
					at: 'CLAUDE_CODE_ENTRYPOINT' put: 'cli';
					at: 'CLAUDE_CODE_SESSION_ID' put: 'x';
					at: 'CLAUDE_AGENT_SDK_VERSION' put: '1';
					at: 'CLAUDE_PID' put: '42';
					at: 'CLAUDE_EFFORT' put: 'high';
					at: 'AI_AGENT' put: 'claude-code';
					at: 'ENABLE_PROMPT_CACHING_1H' put: '1';
					yourself).
	#('CLAUDECODE' 'CLAUDE_CODE_ENTRYPOINT' 'CLAUDE_CODE_SESSION_ID' 'CLAUDE_AGENT_SDK_VERSION' 'CLAUDE_PID' 'CLAUDE_EFFORT' 'AI_AGENT' 'ENABLE_PROMPT_CACHING_1H')
		do: [ :each | self assert: (theNames includes: each) description: [ each ] ].
	self assert: (theNames includes: 'PATH') not.
	self assert: (theNames includes: 'CLAUDE_CONFIG_DIR') not.
	self
		assert: (GtLCommand
				harnessVariablesIn: (Dictionary new
						at: 'CLAUDE_EFFORT' put: 'high';
						at: 'ENABLE_PROMPT_CACHING_1H' put: '1';
						yourself))
		equals: #('AI_AGENT' 'CLAUDECODE' 'CLAUDE_AGENT_SDK_VERSION' 'CLAUDE_CODE_CHILD_SESSION' 'CLAUDE_CODE_ENTRYPOINT' 'CLAUDE_CODE_SESSION_ID' 'CLAUDE_PID').
	self
		assert: ((GtLCommand
				harnessVariablesIn: (Dictionary new
						at: 'CLAUDE_AGENT_SDK_VERSION' put: '1';
						at: 'CLAUDE_EFFORT' put: 'high';
						yourself)) includes: 'CLAUDE_EFFORT').
	self
		assert: ((GtLCommand
				harnessVariablesIn: (Dictionary new
						at: 'AI_AGENT' put: 'other';
						at: 'CLAUDE_EFFORT' put: 'high';
						yourself)) includes: 'CLAUDE_EFFORT') not.
	^ theNames
]

{ #category : 'examples' }
GtLHostExamples >> aLoginProfileThatPrintsIsNoProgram [
	"The login profile prints a banner, a line of ssh-agent and a path of its own before the PATH, and a farewell after it: only the marked line is the PATH, so ps, which is not at its usual place, is in its first folder, and so is git, which is not at its usual place either. The shell runs once, through the host's gate, for every look-up of the image start. csh and tcsh are asked without -l, which they take only alone; a shell that prints no marked line gives no PATH."

	<gtExample>
	<return: #GtLProgramSearch>
	<gtLRequirement: 'agent-workbench/request-9.7 the login shell''s PATH is read from the line it prints after a marker, so what a login profile prints before or after it is never taken for a program, an alias or a shell function neither; it is read once per image start, through the host'>
	| aProcesses aHost theOutput |
	aProcesses := GtLFakeProcesses new.
	aHost := GtLFakeHost on: GtLHost linux processes: aProcesses.
	aHost loginShell: '/bin/zsh'.
	aHost withoutProgram: '/bin/ps'.
	theOutput := String lf
			join: {'Welcome back'.
					'Agent pid 4711'.
					'/home/me/bin/ps'.
					GtLProgramSearch pathMarker , '/run/current-system/sw/bin:/usr/bin'.
					'Bye'}.
	aProcesses output: theOutput ofProgram: '/bin/zsh'.
	self
		assert: (aHost programNamed: 'ps' usually: '/bin/ps')
		equals: '/run/current-system/sw/bin/ps'.
	aHost withoutProgram: '/usr/bin/git'.
	self
		assert: (aHost programNamed: 'git' usually: '/usr/bin/git')
		equals: '/run/current-system/sw/bin/git'.
	self assert: aProcesses commands size equals: 1.
	self
		assert: aProcesses commands first arguments asArray
		equals: {'-l'.
				'-c'.
				'echo "' , GtLProgramSearch pathMarker , '$PATH"'}.
	self
		assert: (aHost changes collect: [ :each | each at: 'intent' ]) asArray
		equals: #('runCommand').
	self
		assert: (GtLProgramSearch commandToPrintThePathWith: '/bin/tcsh') arguments first
		equals: '-c'.
	self assert: (GtLProgramSearch pathInOutput: 'ps: aliased to ps -ef') isNil.
	^ aHost programSearch
]

{ #category : 'examples' }
GtLHostExamples >> aMacWithOtherToolsFirstOnThePathRunsItsOwn [
	"An image started from a shell whose PATH puts GNU coreutils first still runs macOS's cp and du, whose BSD flags (cp -c, du -A) its commands pass; on a system without them (NixOS) the PATH finds them."

	<gtExample>
	<return: #GtLFakeHost>
	<gtLRequirement: 'agent-workbench/request-9.7 a program at its usual place runs there, whatever the image''s PATH puts first, so the flags the commands pass stay right'>
	| aHost aFolder theCommands aNix |
	aHost := self fakeMacHost.
	aHost imagePath: '/opt/homebrew/opt/coreutils/libexec/gnubin:/usr/bin:/bin'.
	aFolder := FileSystem memory / 'a'.
	theCommands := {aHost files
				cloneCommandOfEntries: {aFolder}
				into: FileSystem memory / 'b'.
			aHost files apparentSizeCommandOf: aFolder}.
	self
		assert: (theCommands collect: [ :each | each executable ])
		equals: #('/bin/cp' '/usr/bin/du').
	aNix := GtLFakeHost on: GtLHost linux.
	aNix imagePath: '/run/current-system/sw/bin'.
	#('/bin/cp' '/usr/bin/du' '/bin/du' '/usr/bin/cp')
		do: [ :each | aNix withoutProgram: each ].
	self
		assert: (aNix programNamed: 'du' usually: '/usr/bin/du')
		equals: '/run/current-system/sw/bin/du'.
	self assert: aHost processes commands isEmpty.
	^ aHost
]

{ #category : 'examples' }
GtLHostExamples >> aPidAboveTheLargestIsNoProcess [
	"A pid above the largest one macOS gives names no process: ps refuses it as too large, and its identity is none, as a pid that no process has now. So a lock whose owner names such a pid is stale. On another system the example only answers its processes."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 a pid no process can have is a process that is gone, not a ps that fails'>
	| aProcesses |
	aProcesses := GtLHost current processes.
	aProcesses class == GtLPosixProcesses ifFalse: [ ^ aProcesses ].
	self assert: (aProcesses identityOf: aProcesses largestPid + 1) isNil.
	self assert: (aProcesses identityOf: 999999) isNil.
	^ aProcesses
]

{ #category : 'examples' }
GtLHostExamples >> aPrivateFolderIsClosedToOtherAccounts [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-27 the folder of the files with secret values (the agent environment files) is closed to other accounts (0700), and no secret is written below a folder that another account may change, as one made first by another account in a shared temporary folder (on the real disk)'>
	| aShared aPrivate aRefusal aMode |
	Smalltalk os isWindows ifTrue: [ ^ nil ].
	aShared := (FileLocator temp / ('gtl-private-' , UUID new asString36))
			asFileReference ensureCreateDirectory.
	[ aPrivate := aShared / 'gtl-workbench-user' / 'root-1'.
	aPrivate fileSystem store gtlEnsurePrivateDirectory: aPrivate path.
	aMode := (File modeOf: aPrivate fullName) bitAnd: 8r777.
	self assert: aMode equals: 8r700.
	aShared fileSystem store file: aShared path posixPermissions: 8r777.
	aRefusal := [ aPrivate fileSystem store
			gtlEnsurePrivateDirectory: aPrivate path.
		nil ] on: Error do: [ :anError | anError return: anError messageText ].
	self assert: (aRefusal includesSubstring: 'may be changed by other accounts') ]
		ensure: [ aShared fileSystem store file: aShared path posixPermissions: 8r700.
			aShared ensureDeleteAll ].
	^ aRefusal
]

{ #category : 'examples' }
GtLHostExamples >> aProcessInAFolderWhoseNameIsNotAsciiReadsAsItIs [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 the arguments of a process in a folder whose name is not ASCII read as they are, and its working directory is that folder whatever the Unicode normalization the system answers it in, so the image processes of an installation in such a folder are found by their arguments too (on the real host)'>
	| aProcesses aFolder anImage anIdentity theArguments isInTheFolder |
	aProcesses := GtLHost current processes.
	(aProcesses isKindOf: GtLPosixProcesses) ifFalse: [ ^ aProcesses ].
	aFolder := (FileLocator temp / ('gtl-café-日本-' , UUID new asString36))
			asFileReference ensureCreateDirectory.
	anImage := aFolder / 'GlamorousToolkit.image'.
	[ anIdentity := aProcesses
			basicSpawnDetached: ((GtLCommand
					executable: '/bin/sh'
					arguments: {'-c'.
							'sleep 30; true'.
							anImage fullName})
					workingDirectory: aFolder;
					yourself).
	theArguments := aProcesses processArguments at: anIdentity pid ifAbsent: [ '' ].
	isInTheFolder := aProcesses
			isWorkingDirectoryOf: anIdentity pid
			theFolder: aFolder ]
		ensure: [ anIdentity ifNotNil: [ aProcesses killTree: {anIdentity} ].
			aFolder ensureDeleteAll ].
	self assert: (theArguments endsWith: anImage fullName).
	self assert: isInTheFolder.
	^ theArguments
]

{ #category : 'examples' }
GtLHostExamples >> aProgramIsAnExecutableFile [
	"A file that is not executable, a folder or a relative path is no program of the real host (on the real disk)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 a program is an executable file at an absolute path'>
	| aHost aFolder aFile |
	Smalltalk os isWindows ifTrue: [ ^ nil ].
	aHost := GtLHost current.
	aFolder := (FileLocator temp / ('gtl-program-' , UUID new asString36))
			asFileReference ensureCreateDirectory.
	[ aFile := aFolder / 'tool'.
	aFile writeStreamDo: [ :aStream | aStream nextPutAll: 'exit 0' ].
	aFile fileSystem store file: aFile path posixPermissions: 8r644.
	self assert: (aHost hasProgram: aFile fullName) not.
	aFile fileSystem store file: aFile path posixPermissions: 8r755.
	self assert: (aHost hasProgram: aFile fullName).
	self assert: (aHost hasProgram: aFolder fullName) not.
	self assert: (aHost hasProgram: 'tool') not ]
		ensure: [ aFolder ensureDeleteAll ].
	^ aHost
]

{ #category : 'examples' }
GtLHostExamples >> aProgramIsFoundOnThePathElseAtItsUsualPlace [
	"On a fake Linux whose image PATH holds a relative entry, /opt/tools/bin and /usr/bin: the usual place wins while it is an executable file; else the first folder with the program; a program in no folder is asked for at its usual place (or none), and an absolute name is the answer while it is an executable file. A relative name with a folder is no program. No login shell is given, so none runs."

	<gtExample>
	<return: #GtLFakeHost>
	<gtLRequirement: 'agent-workbench/request-9.7 a program is found by one rule of the host: its usual place while that is an executable file, else the first executable file of its name in a folder of the image''s PATH, then of the login shell''s, else its usual place'>
	| aHost |
	aHost := GtLFakeHost on: GtLHost linux.
	aHost imagePath: 'bin:/opt/tools/bin:/usr/bin/'.
	self
		assert: (aHost programNamed: 'git' usually: '/usr/bin/git')
		equals: '/usr/bin/git'.
	aHost withoutProgram: '/usr/local/bin/git'.
	self
		assert: (aHost programNamed: 'git' usually: '/usr/local/bin/git')
		equals: '/opt/tools/bin/git'.
	aHost withoutProgram: '/opt/tools/bin/git'.
	self
		assert: (aHost programNamed: 'git' usually: '/usr/local/bin/git')
		equals: '/usr/bin/git'.
	aHost withoutProgram: '/usr/bin/git'.
	self
		assert: (aHost programNamed: 'git' usually: '/usr/local/bin/git')
		equals: '/usr/local/bin/git'.
	self assert: (aHost programNamed: 'git' usually: nil) isNil.
	self assert: (aHost programNamed: '/opt/foot' usually: nil) equals: '/opt/foot'.
	aHost withoutProgram: '/opt/foot'.
	self assert: (aHost programNamed: '/opt/foot' usually: nil) isNil.
	self assert: (aHost programNamed: 'tools/git' usually: nil) isNil.
	self assert: aHost processes commands isEmpty.
	self assert: aHost programSearch hasReadTheLoginShell.
	self assert: aHost programSearch loginShell isNil.
	^ aHost
]

{ #category : 'examples' }
GtLHostExamples >> aPsThatFailsIsAnErrorNotAGoneProcess [
	"ps -p of a pid that no process has exits 1 and says nothing: no identity. A ps that fails otherwise (here it refuses the pid) says nothing about a life, and is an error: a long command whose liveness read failed is asked again at its next look, never judged gone (on macOS, whose processes ps reads)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 a ps that fails is an error, never a process that is gone'>
	| aProcesses aText |
	aProcesses := GtLHost current processes.
	aProcesses class == GtLPosixProcesses ifFalse: [ ^ aProcesses ].
	self assert: (aProcesses identityOf: 99999) isNil.
	aText := [ aProcesses identityOf: -1.
		nil ] on: Error do: [ :anError | anError return: anError messageText ].
	self
		assert: aText
		equals: 'ps could not tell whether pid -1 lives (exit code 1): ps: Invalid process id: -1'.
	^ aText
]

{ #category : 'examples' }
GtLHostExamples >> aReadOnlyHostRefusesEveryChange [
	"A signal by the pid alone is tried with a pid above the limit of every system, so a gate that let it through would reach no process."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 planning, checks and previews get a read-only copy of the host: it reads as the host reads and signals GtLReadOnlyHostRefusal on every change of the host and of its services (commands, spawns, long commands, signals, terminations, file changes), also through the host''s processes service; only a reading tool (ps, lsof, df, a checksum) runs on it as a query; the host itself still changes, and its services keep it as their host'>
	| aHost aReadOnly aLocation theRefused aProcessService |
	aHost := self fakeMacHost.
	aHost processes.
	aReadOnly := aHost asReadOnly.
	aLocation := self location: 'journals' path: 'a.json'.
	self assert: aReadOnly isReadOnly.
	self assert: aHost isReadOnly not.
	self assert: aHost processes host == aHost.
	self assert: aReadOnly processes host == aReadOnly.
	self assert: aHost processes host == aHost.
	self assert: (aReadOnly exists: aLocation) not.
	theRefused := OrderedCollection new.
	{aReadOnly.
		GtLHost macOS asReadOnly.
		GtLHost linux asReadOnly}
		do: [ :aHostToTry | 
			(self changesOf: aHostToTry)
				do: [ :anAssociation | 
					self
						assert: (self
								isRefused: [ anAssociation key
										perform: anAssociation value
										withArguments: (Array new: anAssociation value numArgs) ])
						description: [ anAssociation value , ' of '
								, anAssociation key printString , ' ran on a read-only host' ].
					theRefused add: anAssociation key class name , '>>' , anAssociation value ] ].
	self
		assert: (#('GtLPosixProcesses>>runShort:' 'GtLPosixProcesses>>spawnDetached:' 'GtLPosixProcesses>>startLong:exitCodeFile:' 'GtLPosixProcesses>>signal:treeOf:' 'GtLPosixProcesses>>signal:identity:' 'GtLPosixProcesses>>terminate:poller:timeout:' 'GtLLinuxProcesses>>runShort:' 'GtLFakeProcesses>>spawnDetached:' 'GtLFakeHost>>writeJson:to:' 'GtLFakeHost>>download:to:' 'GtLMacHost>>deleteTree:')
				difference: theRefused) isEmpty.
	aProcessService := GtLHost macOS asReadOnly processes.
	self
		assert: ({[ aProcessService
					runShort: (GtLCommand executable: '/usr/bin/touch' arguments: #('/tmp/gtl-read-only')) ].
				[ aProcessService
					spawnDetached: (GtLCommand executable: '/usr/bin/true' arguments: #()) ]}
				allSatisfy: [ :each | self isRefused: each ]).
	self
		assert: (self
				isRefused: [ aReadOnly processes
						query: (GtLCommand executable: '/usr/bin/touch' arguments: #('/tmp/gtl-read-only')) ]).
	self
		assert: (self
				isRefused: [ aReadOnly processes
						query: (GtLCommand executable: '/bin/ps' arguments: #('-A')) ]) not.
	self
		assert: ({[ aReadOnly spawn: (GtLCommand executable: 'gt' arguments: #()) ].
				[ aReadOnly
					kill: (aHost spawn: (GtLCommand executable: 'agent' arguments: #())) ].
				[ aReadOnly run: (GtLCommand executable: '/usr/bin/true' arguments: #()) ]}
				allSatisfy: [ :each | self isRefused: each ]).
	self
		assert: (aHost changes collect: [ :each | each at: 'intent' ]) asArray
		equals: #('spawnDetached').
	aHost writeJson: {'a' -> 1} asDictionary to: aLocation.
	self assert: ((aReadOnly readJson: aLocation) at: 'a') equals: 1.
	self assert: self effectsWithoutTheGate isEmpty.
	^ theRefused asSet asSortedCollection asArray
]

{ #category : 'examples' }
GtLHostExamples >> aReadOnlyHostRunsNoLoginShell [
	"A read-only host may not run the login shell: its look-up takes the usual place and keeps nothing, not even the shell it may not run, so the writable host still reads the shell's PATH."

	<gtExample>
	<return: #GtLFakeHost>
	<gtLRequirement: 'agent-workbench/request-9.7 a read-only host runs no login shell to find a program'>
	| aProcesses aHost |
	aProcesses := GtLFakeProcesses new.
	aHost := GtLFakeHost on: GtLHost linux processes: aProcesses.
	aHost loginShell: '/bin/bash'.
	aHost withoutProgram: '/bin/ps'.
	aProcesses
		output: GtLProgramSearch pathMarker , '/run/current-system/sw/bin'
		ofProgram: '/bin/bash'.
	self
		assert: (aHost asReadOnly programNamed: 'ps' usually: '/bin/ps')
		equals: '/bin/ps'.
	self assert: aProcesses commands isEmpty.
	self assert: aHost programSearch hasReadTheLoginShell not.
	self assert: aHost programSearch loginShell isNil.
	self
		assert: (aHost programNamed: 'ps' usually: '/bin/ps')
		equals: '/run/current-system/sw/bin/ps'.
	self assert: aProcesses commands size equals: 1.
	^ aHost
]

{ #category : 'examples' }
GtLHostExamples >> aReadingToolWithATimeoutRunsInTheReadingLocaleToo [
	"A reading tool that may take a while (query:timeout:, as du of a large tree) runs in the reading locale as a short one (query:) does: ps's start time reads the same through both while the image has the locale of another language (on the real host)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 a reading tool''s output reads the same whatever locale and time zone the image runs in: it runs in the C locale and in UTC, with or without a timeout'>
	| aProcesses aCommand theValues thePrevious aShort aLong |
	aProcesses := GtLHost current processes.
	(aProcesses isKindOf: GtLPosixProcesses) ifFalse: [ ^ aProcesses ].
	aCommand := GtLCommand
			executable: aProcesses psExecutable
			arguments: {'-o'.
					'lstart='.
					'-p'.
					aProcesses currentProcessId printString}.
	(aProcesses readingCommandOf: aCommand) environment isEmpty
		ifTrue: [ ^ aProcesses ].
	theValues := {'LC_ALL' -> 'de_DE.UTF-8'.
			'LANG' -> 'de_DE.UTF-8'.
			'LC_TIME' -> 'de_DE.UTF-8'}.
	thePrevious := theValues
			collect: [ :each | each key -> (OSEnvironment current at: each key ifAbsent: [ nil ]) ].
	[ theValues
		do: [ :each | OSEnvironment current setEnv: each key value: each value ].
	aShort := (aProcesses query: aCommand) output trimBoth.
	aLong := (aProcesses query: aCommand timeout: 10 seconds) output trimBoth ]
		ensure: [ thePrevious
				do: [ :each | 
					[ each value
						ifNil: [ OSEnvironment current unsetEnv: each key ]
						ifNotNil: [ OSEnvironment current setEnv: each key value: each value ] ]
						on: Error
						do: [ :anError | anError return: nil ] ] ].
	self assert: aShort notEmpty.
	self assert: aLong equals: aShort.
	^ aLong
]

{ #category : 'examples' }
GtLHostExamples >> aRegistryPathWithShellCharactersReachesTheHook [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 the hook command writes its record into the registry folder whatever characters its path holds: a quote, a double quote, a dollar sign, a backtick, a backslash (run with /bin/sh on the real host)'>
	| aProcesses aFolder aRegistry aCommand aResult theRecords |
	aProcesses := GtLHost current processes.
	(aProcesses isKindOf: GtLPosixProcesses) ifFalse: [ ^ aProcesses ].
	aFolder := (FileLocator temp / ('gtl-hook-' , UUID new asString36)) asFileReference ensureCreateDirectory.
	^ [ aRegistry := aFolder / 'it''s "a" $HOME `true` \ registry'.
		aCommand := GtLPosixShell new registryHookCommandFor: 'stop' registry: aRegistry fullName.
		aResult := aProcesses
				runShort: (GtLCommand
						executable: '/bin/sh'
						arguments: {'-c'.
								'printf record | ' , aCommand}).
		self assert: aResult isSuccess.
		theRecords := aRegistry children.
		self assert: theRecords size equals: 1.
		self assert: (theRecords first basename beginsWith: 'none.stop.').
		self assert: theRecords first contents equals: 'record'.
		self assert: aFolder children size equals: 1.
		theRecords ]
		ensure: [ aFolder ensureDeleteAll ]
]

{ #category : 'examples' }
GtLHostExamples >> aReusedPidIsAnotherProcess [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 a process is its pid and its start time: once the OS gives the pid to another process, the identity that was owned is no longer alive, and the host finds no process for it'>
	| aHost aProcess anIdentity anOther |
	aHost := self fakeMacHost.
	aProcess := aHost processes spawnNamed: 'an agent image'.
	anIdentity := aProcess asProcessIdentity.
	self assert: (aHost isAlive: aProcess).
	self
		assert: (aHost processWithPid: aProcess pid startTime: aProcess startTime)
		equals: aProcess.
	anOther := aHost reusePid: aProcess pid name: 'another program'.
	self assert: anOther pid equals: aProcess pid.
	self assert: anOther startTime ~= aProcess startTime.
	self
		assert: (aHost processWithPid: aProcess pid startTime: aProcess startTime) isNil.
	self assert: (anIdentity isAliveIn: aHost processes) not.
	self
		assert: ((aHost processes identityOf: aProcess pid) isSameProcessAs: anIdentity) not.
	aHost
		kill: (GtLHostProcess
				identity: anOther asProcessIdentity
				name: anOther name
				host: aHost).
	self assert: anOther isAlive not.
	^ aHost processes processes
]

{ #category : 'examples' }
GtLHostExamples >> aStoredIdentityNeverListsAProcessGroup [
	"Only the step that started a long command lists the process group its wrapper led (GtLStepContext>>#stopTheGroupLeftBy:). An identity read back from a record is refused: once its process is gone, a group of that id may be another program's."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 the process group a process led is listed only for a process the host started, never for a stored identity'>
	| aHost aWrapper aChild aRefusal |
	aHost := self fakeMacHost.
	aWrapper := aHost processes spawnNamed: 'a wrapper'.
	aChild := (aHost processes spawnNamed: 'its cp')
			processGroup: aWrapper pid;
			yourself.
	self
		assert: ((aHost processGroupLeftBy: aWrapper) collect: [ :each | each pid ]) asArray
		equals: {aChild pid}.
	aRefusal := [ aHost processGroupLeftBy: aWrapper asProcessIdentity.
		nil ] on: Error do: [ :anError | anError return: anError messageText ].
	self
		assert: aRefusal
		equals: 'the process group of a stored identity is never listed: '
				, aWrapper asProcessIdentity printString.
	^ aHost
]

{ #category : 'examples' }
GtLHostExamples >> aTreeIsSignalledOnlyWhileItsRootIsTheProcessItNames [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 a signal to a tree reaches each member by identity: once the root ended and the OS gave its pid to another process, neither that process nor its children get it'>
	| aHost anOwned anIdentity aStranger aStrangersChild aLive aLiveChild |
	aHost := self fakeMacHost.
	anOwned := aHost processes spawnNamed: 'an owned child'.
	anIdentity := anOwned asProcessIdentity.
	aStranger := aHost reusePid: anOwned pid name: 'another program'.
	aStrangersChild := (aHost processes spawnNamed: 'a child of the other program')
			parentPid: aStranger pid;
			yourself.
	aHost signal: 'TERM' treeOf: anIdentity.
	self assert: aStranger signals isEmpty.
	self assert: aStrangersChild signals isEmpty.
	aLive := aHost processes spawnNamed: 'a live process'.
	aLiveChild := (aHost processes spawnNamed: 'its child')
			parentPid: aLive pid;
			yourself.
	aHost signal: 'TERM' treeOf: aLive asProcessIdentity.
	self assert: aLive signals asArray equals: #('TERM').
	self assert: aLiveChild signals asArray equals: #('TERM').
	^ aHost processes processes
]

{ #category : 'examples' }
GtLHostExamples >> anIdentityReadsTheSameUnderAnyLocale [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 a process identity and its CPU share read the same whatever locale and time zone the image runs in: the start time and the numbers are read in the C locale and in UTC, also when the image has LC_ALL, LANG, LC_TIME, LC_NUMERIC of another language and TZ of another zone (on the real host)'>
	| aProcesses aPid aBefore anAfter theValues thePrevious anOsState |
	aProcesses := GtLHost current processes.
	(aProcesses isKindOf: GtLPosixProcesses) ifFalse: [ ^ aProcesses ].
	aPid := aProcesses currentProcessId.
	aBefore := aProcesses identityOf: aPid.
	theValues := {'LC_ALL' -> 'de_DE.UTF-8'.
			'LANG' -> 'de_DE.UTF-8'.
			'LC_TIME' -> 'de_DE.UTF-8'.
			'LC_NUMERIC' -> 'de_DE.UTF-8'.
			'TZ'
				-> ((OSEnvironment current at: 'TZ' ifAbsent: [ '' ]) = 'Asia/Tokyo'
						ifTrue: [ 'America/New_York' ]
						ifFalse: [ 'Asia/Tokyo' ])}.
	thePrevious := theValues
			collect: [ :each | each key -> (OSEnvironment current at: each key ifAbsent: [ nil ]) ].
	[ theValues
		do: [ :each | OSEnvironment current setEnv: each key value: each value ].
	anAfter := aProcesses identityOf: aPid.
	anOsState := aProcesses osStateOf: anAfter ]
		ensure: [ thePrevious
				do: [ :each | 
					[ each value
						ifNil: [ OSEnvironment current unsetEnv: each key ]
						ifNotNil: [ OSEnvironment current setEnv: each key value: each value ] ]
						on: Error
						do: [ :anError | anError return: nil ] ] ].
	self assert: anAfter startTime equals: aBefore startTime.
	self assert: (aBefore isSameProcessAs: anAfter).
	self assert: anOsState notNil.
	^ anAfter
]

{ #category : 'asserting' }
GtLHostExamples >> assertView: aSelector of: anObject [
	"The view aSelector of anObject renders without error, as the inspector shows it (a forward view as the view it forwards to)."

	| aView aResult |
	aView := anObject perform: aSelector with: GtPhlowEmptyView new.
	(aView respondsTo: #computeForwardedView)
		ifTrue: [ aView := aView computeForwardedView ].
	aResult := GtPhlowViewTester new testView: aView.
	self
		assert: aResult isOk
		description: [ aSelector , ' fails on ' , anObject printString ]
]

{ #category : 'examples' }
GtLHostExamples >> canonicalKeysAreRealPathsFoldedWhereTheFileSystemIs [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 a resource key is the real path, case-folded where the file system is not case sensitive: gt-1 and GT-1 are one key on macOS and two on Linux, /tmp is /private/tmp on macOS, and a folder keeps its key when it comes into existence (the real path of its longest existing parent, then the rest)'>
	| aMac aLinux aFolder aKey |
	aMac := self fakeMacHost.
	aLinux := GtLFakeHost on: GtLHost linux.
	self
		assert: (aMac canonicalKeyOf: (self location: 'sessions' path: 'gt-1'))
		equals: (aMac canonicalKeyOf: (self location: 'sessions' path: 'GT-1')).
	self
		assert: (aLinux canonicalKeyOf: (self location: 'sessions' path: 'gt-1'))
				~= (aLinux canonicalKeyOf: (self location: 'sessions' path: 'GT-1')).
	aFolder := (FileLocator temp / ('gtl-key-' , UUID new asString36)) asFileReference ensureCreateDirectory.
	[ aKey := GtLHost linux canonicalKeyOf: aFolder / 'gt-2' / 'image'.
	(aFolder / 'gt-2' / 'image') ensureCreateDirectory.
	self assert: (GtLHost linux canonicalKeyOf: aFolder / 'gt-2' / 'image') equals: aKey ]
		ensure: [ aFolder ensureDeleteAll ].
	aFolder := FileSystem disk root / 'private' / 'tmp'.
	(Smalltalk os isMacOS and: [ aFolder exists ])
		ifTrue: [ self
				assert: (GtLHost macOS canonicalKeyOf: FileSystem disk root / 'tmp')
				equals: '/private/tmp'.
			self
				assert: (GtLHost macOS canonicalKeyOf: FileSystem disk root / 'tmp' / 'gtl-not-there' / 'gt-1')
				equals: '/private/tmp/gtl-not-there/gt-1' ].
	^ aMac canonicalKeyOf: (self location: 'sessions' path: 'GT-1')
]

{ #category : 'private' }
GtLHostExamples >> changesOf: aHost [
	"Every change of aHost and of its services, taken from their methods: a method that passes the host's one gate (change:do:, a fake host's change:with:do:), receiver -> selector."

	| theChanges |
	theChanges := OrderedCollection new.
	{aHost}
		, (#(#processes #files #account #layout #ports)
				collect: [ :each | aHost perform: each ])
		do: [ :aReceiver | 
			((aReceiver class withAllSuperclasses
				select: [ :each | self hostPackageNames includes: each package name ])
				flatCollect: [ :each | each selectors ]) asSet
				do: [ :aSelector | 
					((#(#change:do: #change:with:do:) includes: aSelector) not
						and: [ (aReceiver class lookupSelector: aSelector) messages
								includesAny: #(#change:do: #change:with:do:) ])
						ifTrue: [ theChanges add: aReceiver -> aSelector ] ] ].
	^ theChanges
]

{ #category : 'examples' }
GtLHostExamples >> concurrentLookUpsReadTheLoginShellOnce [
	"Three look-ups of a program that is not at its usual place start while the first one's login shell still runs: the others wait for it and take its PATH, so the shell runs once."

	<gtExample>
	<return: #OrderedCollection>
	<gtLRequirement: 'agent-workbench/request-9.7 concurrent look-ups of programs read the login shell once'>
	| aProcesses aHost aGate aDone theAnswers |
	aProcesses := GtLFakeProcesses new.
	aHost := GtLFakeHost on: GtLHost linux processes: aProcesses.
	aHost loginShell: '/bin/sh'.
	aHost withoutProgram: '/bin/ps'.
	aProcesses
		output: GtLProgramSearch pathMarker , '/opt/bin'
		ofProgram: '/bin/sh'.
	aGate := Semaphore new.
	aProcesses outputGate: aGate.
	aDone := Semaphore new.
	theAnswers := OrderedCollection new.
	3
		timesRepeat: [ [ [ theAnswers add: (aHost programNamed: 'ps' usually: '/bin/ps') ]
				on: Error
				do: [ :anError | theAnswers add: anError messageText ].
			aDone signal ] forkAt: Processor activePriority + 1 ].
	aGate signal.
	3 timesRepeat: [ aDone waitTimeoutMilliseconds: 2000 ].
	self
		assert: theAnswers asArray
		equals: #('/opt/bin/ps' '/opt/bin/ps' '/opt/bin/ps').
	self assert: aProcesses commands size equals: 1.
	^ theAnswers
]

{ #category : 'examples' }
GtLHostExamples >> eachHostRendersTheSameIntentAsItsOwnCommand [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 steps ask the host for an intent, never a command: the same unpack is ditto on macOS and bsdtar on Linux (unzip where bsdtar is not installed; a checksum is computed in the image on every system), and Windows refuses it with its reason before anything happens'>
	| theHosts theNatives anArchive |
	theHosts := {GtLFakeHost on: GtLHost macOS.
			GtLFakeHost on: GtLHost linux.
			GtLFakeHost on: GtLHost windows}.
	anArchive := STONJSON
			toString: {'files' -> {'GlamorousToolkit.image' -> 'image'} asDictionary} asDictionary.
	theNatives := theHosts
			collect: [ :aHost | 
				(aHost fileAt: (self location: 'downloads' path: 'gt.zip'))
					writeStreamDo: [ :s | s nextPutAll: anArchive ].
				[ aHost
					unpack: (self location: 'downloads' path: 'gt.zip')
					into: (self location: 'images' path: 'gt').
				(aHost changes detect: [ :each | (each at: 'intent') = 'unpackArchive' ])
					at: 'native' ]
					on: GtLHostRefusal
					do: [ :aRefusal | aRefusal return: aRefusal messageText ] ].
	self
		assert: theNatives first
		equals: '''/usr/bin/ditto'' ''-x'' ''-k'' ''/downloads/gt.zip'' ''/images/gt'''.
	self
		assert: theNatives second
		equals: '''/usr/bin/bsdtar'' ''-xf'' ''/downloads/gt.zip'' ''-C'' ''/images/gt'''.
	self
		assert: theNatives third
		equals: 'Unpacking an archive is not built for Windows yet: it needs a shell and its commands'.
	self assert: theHosts third changes isEmpty.
	theHosts second withoutProgram: '/usr/bin/bsdtar'.
	self
		assert: (theHosts second files
				unpackCommandOf: (theHosts second fileAt: (self location: 'downloads' path: 'gt.zip'))
				into: (theHosts second fileAt: (self location: 'images' path: 'gt2')))
				commandString
		equals: '''/usr/bin/unzip'' ''-q'' ''-o'' ''/downloads/gt.zip'' ''-d'' ''/images/gt2'''.
	theHosts second withoutProgram: '/usr/bin/unzip'.
	self
		assert: ([ theHosts second files
				unpackCommandOf: (theHosts second fileAt: (self location: 'downloads' path: 'gt.zip'))
				into: (theHosts second fileAt: (self location: 'images' path: 'gt2')).
			nil ] on: Error do: [ :anError | anError messageText ])
		equals: 'Unpacking an archive on Linux needs bsdtar or unzip: install one of them (the package libarchive-tools or unzip)'.
	self
		assert: (theHosts second files
				sha256Of: (theHosts second fileAt: (self location: 'downloads' path: 'gt.zip')))
		equals: (SHA256 hashMessage: anArchive asByteArray) hex.
	self assert: theHosts second processes commands isEmpty.
	self
		assert: (theHosts first
				fileAt: (self location: 'images' path: 'gt/GlamorousToolkit.image'))
				contents
		equals: 'image'.
	^ theNatives
]

{ #category : 'examples' }
GtLHostExamples >> eachHostSaysWhichPathsAreAbsolute [
	"An absolute path names the same file whatever folder a process starts in. macOS and Linux read a slash first; Windows reads a drive and a separator or a network share, and reads a slash first as a folder of the drive a process starts on. A fake host keeps the rule of the system it plays."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 each host says which paths are absolute by the rule of its system'>
	| aWindows |
	{GtLHost macOS.
		GtLHost linux.
		GtLFakeHost on: GtLHost macOS}
		do: [ :aHost | 
			self assert: (aHost isAbsolutePath: '/Users/someone/agents').
			self assert: (aHost isAbsolutePath: 'agents') not.
			self assert: (aHost isAbsolutePath: 'C:\Users\someone') not ].
	aWindows := GtLFakeHost on: GtLHost windows.
	{GtLHost windows.
		aWindows}
		do: [ :aHost | 
			self assert: (aHost isAbsolutePath: 'C:\Users\someone\agents').
			self assert: (aHost isAbsolutePath: 'd:/agents').
			self assert: (aHost isAbsolutePath: '\\server\share\agents').
			self assert: (aHost isAbsolutePath: '/Users/someone/agents') not.
			self assert: (aHost isAbsolutePath: 'C:agents') not.
			self assert: (aHost isAbsolutePath: 'agents') not ].
	^ aWindows
]

{ #category : 'private' }
GtLHostExamples >> effectsWithoutTheGate [
	"The methods of the host's services that send a basic effect (a native run, spawn or signal) without being one, query:, or a change through the gate: a new effect that skips the gate shows here."

	| theLeaves theAllowed |
	theLeaves := #(#basicRun: #basicSpawnDetached: #basicSpawnDetached:withShell: #basicStartLong:exitCodeFile: #basicSignal:pid: #basicSignal:treeOf:).
	theAllowed := theLeaves , #(#query:).
	^ (GtLHostService withAllSubclasses
		select: [ :each | self hostPackageNames includes: each package name ])
		flatCollect: [ :aClass | 
			aClass methods
				select: [ :aMethod | 
					(theAllowed includes: aMethod selector) not
						and: [ (aMethod messages includesAny: theLeaves)
								and: [ (aMethod messages includesAny: #(#change:do: #change:with:do:)) not ] ] ]
				thenCollect: [ :aMethod | aMethod printString ] ]
]

{ #category : 'examples' }
GtLHostExamples >> everyShellLineOfThePosixShellReadsUnderDash [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-11 every line and script the POSIX shell writes is POSIX: dash, /bin/sh of Debian and Ubuntu, reads each one without a syntax error (dash -n, where it is installed)'>
	| aShell aFolder aCommand theLines theRefused |
	aShell := GtLPosixShell new.
	'/bin/dash' asFileReference exists ifFalse: [ ^ aShell ].
	aFolder := FileLocator temp asFileReference / 'gtl dash $x'.
	aCommand := (GtLCommand
			executable: '/bin/echo'
			arguments: #('it''s' '$HOME' 'a"b'))
			workingDirectory: aFolder;
			environment: (OrderedDictionary new
					at: 'A' put: 'x y';
					yourself);
			removedVariables: #('CLAUDECODE');
			logFile: aFolder / 'log';
			yourself.
	theLines := {aShell detachedLineOf: aCommand.
			aShell commandLineOf: aCommand.
			(aShell envPrefixOf: {'A' -> 'x y'} removing: #('B')) , 'true'.
			aShell
				handRunLineOf: 'claude'
				in: aFolder fullName
				removing: #('CLAUDECODE')
				requiring: #('GTL_WORKBENCH_LAUNCH_ID').
			aShell loginScriptSaying: 'it''s ready' running: 'claude'.
			aShell
				wrapperContentsIn: aFolder
				unsetting: #('CLAUDECODE' 'GTL_X')
				environmentFile: aFolder / 'a.env'
				lines: {aShell pidLine: aFolder / 'run.pid'.
						aShell
							exitLineIfExists: aFolder / 'cancelled'
							removing: aFolder / 'run.pid'}
				commandLine: 'claude '
						, (aShell promptArgumentAfterOptionsFrom: aFolder / 'prompt.txt').
			aShell
				environmentFileContentsOf: (OrderedDictionary new
						at: 'TOKEN' put: 'a''b$c';
						yourself).
			aShell registryHookCommandFor: 'Stop' registry: aFolder fullName.
			aShell registryHookCommandFromEnvironmentFor: 'Stop'}.
	theRefused := theLines
			reject: [ :each | 
				(GtLHost current processes
					basicRun: (GtLCommand
							executable: '/bin/dash'
							arguments: {'-n'.
									'-c'.
									each})) isSuccess ].
	self
		assert: theRefused isEmpty
		description: [ 'dash refuses: ' , theRefused first ].
	^ theLines
]

{ #category : 'private' }
GtLHostExamples >> fakeMacHost [
	^ GtLFakeHost on: (GtLHost macOS architecture: 'aarch64')
]

{ #category : 'examples' }
GtLHostExamples >> hostOfASystemIsTheWorkbenchsOwnOverAClientSubclass [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 the host of a system is the workbench''s own, whatever the order of the classes: a client''s subclass of it is never detected; a client sets its host'>
	| aClientHost theFound |
	aClientHost := GtLMacHost newAnonymousSubclass.
	theFound := {{aClientHost. GtLMacHost}.
			{GtLMacHost. aClientHost}}
			collect: [ :theClasses | GtLHost hostClassAmong: theClasses such: [ :each | each systemName = 'MacOS' ] ifNone: [ nil ] ].
	self assert: theFound equals: {GtLMacHost. GtLMacHost}.
	self assert: (GtLHost named: 'MacOS' architecture: 'aarch64') class equals: GtLMacHost.
	self
		assert: (GtLHost hostClassAmong: {aClientHost} such: [ :each | each systemName = 'Linux' ] ifNone: [ nil ])
		equals: nil.
	^ theFound
]

{ #category : 'examples' }
GtLHostExamples >> hostOfTheImageIsDetectedOncePerImageStart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 the host of an image is detected once per image start: the same object until the image starts again, then detected again'>
	| aPrevious aFirst anAfterStart |
	aPrevious := GtLHost classVarNamed: #Current.
	^ [ GtLHost current: nil.
	aFirst := GtLHost current.
	self assert: GtLHost current == aFirst.
	GtLHost classVarNamed: #DetectedSession put: Object new.
	anAfterStart := GtLHost current.
	self assert: anAfterStart ~~ aFirst.
	self assert: anAfterStart class equals: aFirst class.
	self assert: GtLHost current == anAfterStart.
	anAfterStart ] ensure: [ GtLHost current: aPrevious ]
]

{ #category : 'private' }
GtLHostExamples >> hostPackageNames [
	"The host's package and its examples package, which holds the fake host and the fake processes."

	^ #('Gt4Llm-Host' 'Gt4Llm-Host-Examples')
]

{ #category : 'private' }
GtLHostExamples >> isRefused: aBlock [
	^ [ aBlock value.
	false ] on: GtLReadOnlyHostRefusal do: [ :anError | anError return: true ]
]

{ #category : 'private' }
GtLHostExamples >> linesOfADetachedProcessWithShell: aShellPath [
	"What a detached process started by aShellPath writes: the descriptors it has open (ls /dev/fd, which opens one or two of its own to list them), then its process group."

	| aLog aCommand theLines |
	aLog := FileReference newTempFilePrefix: 'gtl-detached-' suffix: '.txt'.
	aCommand := (GtLCommand
			executable: '/bin/sh'
			arguments: #('-c' 'ls /dev/fd; ps -o pgid= -p $$'))
			logFile: aLog;
			yourself.
	[ GtLHost current processes basicSpawnDetached: aCommand withShell: aShellPath.
	theLines := #().
	60
		timesRepeat: [ theLines isEmpty
				ifTrue: [ (Delay forMilliseconds: 50) wait.
					(aLog exists
						and: [ aLog contents lines anySatisfy: [ :each | each trimBoth size > 2 ] ])
						ifTrue: [ theLines := aLog contents lines collect: [ :each | each trimBoth ] ] ] ] ]
		ensure: [ aLog ensureDelete ].
	^ theLines asArray
]

{ #category : 'examples' }
GtLHostExamples >> linuxProcessGroupsComeFromProc [
	"On Linux the group of a process is field 5 of /proc/<pid>/stat. Here the cp 4243 is in the group of its wrapper 4242 while its parent is init, and the git 4244, a child of the wrapper, leads a group of its own: the group of 4242 is the cp."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 on Linux the process group of a process is field 5 of /proc/<pid>/stat, read with its start time from the same file'>
	| aProc aProcesses |
	aProc := FileSystem memory root / 'proc'.
	self
		proc: aProc
		pid: 4242
		parent: 1
		group: 4242
		start: '987654'
		command: 'sh'
		arguments: #('/bin/sh' '-c' 'cp')
		cwd: '/gt'.
	self
		proc: aProc
		pid: 4243
		parent: 1
		group: 4242
		start: '987700'
		command: 'cp'
		arguments: #('/bin/cp' '-R')
		cwd: '/gt'.
	self
		proc: aProc
		pid: 4244
		parent: 4242
		group: 4244
		start: '987800'
		command: 'git'
		arguments: #('/usr/bin/git' 'status')
		cwd: '/gt'.
	aProcesses := GtLLinuxProcesses new
			host: GtLHost linux;
			procDirectory: aProc;
			yourself.
	self
		assert: ((aProcesses groupMembersOf: (aProcesses identityOf: 4242))
				collect: [ :each | each pid -> each startTime ]) asArray
		equals: {4243 -> '987700'}.
	^ aProcesses processGroupListing
]

{ #category : 'examples' }
GtLHostExamples >> linuxProcessesComeFromProc [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 on Linux a process''s start time is field 22 of /proc/<pid>/stat, exact where ps has one-second resolution; its parent, its arguments, its program (exe), its resident memory (VmRSS, whatever the page size) and its working directory come from /proc too, so the tree and the image processes of an installation are found as on macOS'>
	| aProc aProcesses anIdentity |
	aProc := FileSystem memory root / 'proc'.
	self
		proc: aProc
		pid: 4242
		parent: 1
		start: '987654'
		command: 'Glamorous Toolkit'
		arguments: #('/gt/bin/GlamorousToolkit-cli' '/gt/GlamorousToolkit.image')
		cwd: '/gt'.
	self
		proc: aProc
		pid: 4243
		parent: 4242
		start: '987700'
		command: 'git'
		arguments: #('/usr/bin/git' 'status')
		cwd: '/gt'.
	aProcesses := GtLLinuxProcesses new
			host: GtLHost linux;
			procDirectory: aProc;
			yourself.
	anIdentity := aProcesses identityOf: 4242.
	self assert: anIdentity startTime equals: '987654'.
	self assert: (aProcesses startTimeOf: 4243) equals: '987700'.
	self assert: (aProcesses identityOf: 999) isNil.
	self
		assert: (aProcesses processArguments at: 4242)
		equals: '/gt/bin/GlamorousToolkit-cli /gt/GlamorousToolkit.image'.
	self assert: (aProcesses workingDirectoryOf: 4242) equals: '/gt'.
	self assert: (aProcesses executablePathOf: 4242) equals: '/gt/bin/GlamorousToolkit-cli'.
	self assert: (aProcesses residentKilobytesOf: anIdentity) equals: 524288.
	self
		assert: ((aProcesses treeOf: anIdentity) collect: [ :each | each pid ]) asArray
		equals: #(4242 4243).
	self
		assert: ((aProcesses treeOf: anIdentity) last isSameProcessAs: (aProcesses identityOf: 4243)).
	^ aProcesses processListing
]

{ #category : 'private' }
GtLHostExamples >> location: aRoot path: aPath [
	"A location as the operation core names one: a root of the host and a path in it."

	^ GtLExampleLocation root: aRoot path: aPath
]

{ #category : 'examples' }
GtLHostExamples >> macOSAndLinuxNameTheirFilesAndCommands [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 the host names its VM, its downloads and the commands of its intents: the .app VM, MacOS assets, ditto and cp -c on macOS; bin/ VM, Linux assets, bsdtar and cp --reflink=auto on Linux; Windows has no capability'>
	| aMac aLinux aFolder |
	aMac := GtLHost macOS architecture: 'aarch64'.
	aLinux := GtLHost linux architecture: 'x86_64'.
	aFolder := FileSystem memory root / 'gt'.
	self
		assert: (aMac layout vmExecutableIn: aFolder) fullName
		equals: '/gt/GlamorousToolkit.app/Contents/MacOS/GlamorousToolkit-cli'.
	self
		assert: (aLinux layout vmExecutableIn: aFolder) fullName
		equals: '/gt/bin/GlamorousToolkit-cli'.
	self assert: aMac layout releasePlatformName equals: 'MacOS-aarch64'.
	self assert: aLinux layout releasePlatformName equals: 'Linux-x86_64'.
	self assert: aLinux layout installerTarget equals: 'x86_64-unknown-linux-gnu'.
	self
		assert: (aMac files cloneCommandOfEntries: {aFolder} into: aFolder / 'copy') arguments
				first
		equals: '-c'.
	self
		assert: (aLinux files cloneCommandOfEntries: {aFolder} into: aFolder / 'copy') arguments
				first
		equals: '--reflink=auto'.
	self assert: aMac isCaseSensitive not.
	self assert: aLinux isCaseSensitive.
	self assert: GtLHost windows capabilities isEmpty.
	^ {aMac.
		aLinux}
]

{ #category : 'private' }
GtLHostExamples >> pidsRunning: anArgumentLine in: aProcesses within: aDuration [
	"The pids whose argument line is anArgumentLine, asked again until none is left or aDuration has passed."

	| theDeadline thePids |
	theDeadline := DateAndTime now + aDuration.
	[ thePids := (aProcesses processArguments associations
			select: [ :each | each value = anArgumentLine ]) collect: [ :each | each key ].
	thePids notEmpty and: [ DateAndTime now < theDeadline ] ]
		whileTrue: [ (Delay forMilliseconds: 100) wait ].
	^ thePids asArray
]

{ #category : 'private' }
GtLHostExamples >> proc: aProcDirectory pid: aPid parent: aParent group: aGroup start: aStart command: aName arguments: theArguments cwd: aPath [
	"A memory /proc entry: stat with the fields a Linux kernel writes (field 4 the parent, field 5 the process group, field 22 the start time), cmdline with NUL after each argument, status with VmRSS, cwd, exe and an open file as files holding their targets."

	| aDirectory theFields |
	aDirectory := (aProcDirectory / aPid printString) ensureCreateDirectory.
	theFields := (1 to: 50) collect: [ :each | '0' ].
	theFields at: 1 put: 'S'.
	theFields at: 2 put: aParent printString.
	theFields at: 3 put: aGroup printString.
	theFields at: 20 put: aStart.
	theFields at: 22 put: '1024'.
	aDirectory / 'stat'
		writeStreamDo: [ :s | 
			s
				nextPutAll: aPid printString;
				nextPutAll: ' (';
				nextPutAll: aName;
				nextPutAll: ') ';
				nextPutAll: (' ' join: theFields) ].
	aDirectory / 'cmdline'
		writeStreamDo: [ :s | 
			theArguments
				do: [ :each | 
					s
						nextPutAll: each;
						nextPut: Character null ] ].
	aDirectory / 'cwd' writeStreamDo: [ :s | s nextPutAll: aPath ].
	aDirectory / 'exe' writeStreamDo: [ :s | s nextPutAll: theArguments first ].
	aDirectory / 'status'
		writeStreamDo: [ :s | 
			s
				nextPutAll: 'Name:	' , aName;
				lf;
				nextPutAll: 'VmRSS:	  524288 kB';
				lf ].
	(aDirectory / 'fd') ensureCreateDirectory.
	^ aDirectory
]

{ #category : 'private' }
GtLHostExamples >> proc: aProcDirectory pid: aPid parent: aParent start: aStart command: aName arguments: theArguments cwd: aPath [
	^ self
		proc: aProcDirectory
		pid: aPid
		parent: aParent
		group: 0
		start: aStart
		command: aName
		arguments: theArguments
		cwd: aPath
]

{ #category : 'examples' }
GtLHostExamples >> realProcessesAreNeverAskedAboutAFileInMemory [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 the processes of a machine are never asked about a file in memory: an example whose environment would run a real ps or lsof on a memory installation fails, before anything runs'>
	| anImage theTexts |
	anImage := FileSystem memory / 'installations' / 'gt-1' / 'GlamorousToolkit.image'.
	theTexts := {GtLHost macOS.
			GtLHost linux}
			collect: [ :aHost | [ aHost processes imageProcessesNaming: anImage. nil ] on: Error do: [ :anError | anError messageText ] ].
	self
		assert: theTexts
		equals: (Array new: 2 withAll: 'the processes of this machine were asked about a file in memory: /installations/gt-1/GlamorousToolkit.image').
	self assert: ((GtLFakeHost on: GtLHost macOS) processes imageProcessesNaming: anImage) isEmpty.
	^ theTexts
]

{ #category : 'examples' }
GtLHostExamples >> shellQuotesEveryWordAsOne [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 the POSIX shell quotes a word with quotes, double quotes, dollars, backticks and spaces as one word that the shell does not expand'>
	| aShell theWords |
	aShell := GtLHost macOS shell.
	theWords := #('it''s' 'say "hi"' '$HOME' '`date`' 'a  b').
	self
		assert: (theWords collect: [ :each | aShell quoted: each ])
		equals: #('''it''\''''s''' '''say "hi"''' '''$HOME''' '''`date`''' '''a  b''').
	^ theWords collect: [ :each | each -> (aShell quoted: each) ]
]

{ #category : 'examples' }
GtLHostExamples >> spotlightHoldingANewImageIsNoImageProcess [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-8 a process that has an installation''s image file open is an image of it only when it is a GT VM: Spotlight''s mds, which opens a freshly copied image, does not refuse a Create or a Start, while a VM that has it open does, also one opened from the Finder in a folder with a space, whose argument line names no image; a process that names the image but is no VM (a shell, our own lsof) is none'>
	| aHost anImage aMds aVm aFinderVm |
	aHost := self fakeMacHost.
	anImage := (aHost fileAt: (self location: 'images' path: 'gt-1/GlamorousToolkit.image'))
			ensureCreateFile.
	aMds := aHost processes
			add: 'mds'
			arguments: '/System/Library/Frameworks/CoreServices.framework/Frameworks/Metadata.framework/Support/mds'.
	aMds openFiles: {anImage fullName}.
	self assert: (aHost processes pidsHolding: {anImage}) asArray equals: {aMds pid}.
	self assert: (aHost processes imageProcessesNaming: anImage) isEmpty.
	aHost processes add: 'zsh' arguments: '/bin/zsh -c cp ' , anImage fullName , ' /tmp'.
	aHost processes add: 'lsof' arguments: '/usr/sbin/lsof -t -- ' , anImage fullName.
	self assert: (aHost processes imageProcessesNaming: anImage) isEmpty.
	aVm := aHost processes
			add: 'GlamorousToolkit-cli'
			arguments: '/images/gt-1/GlamorousToolkit.app/Contents/MacOS/GlamorousToolkit-cli --interactive'.
	aVm openFiles: {anImage fullName}.
	self
		assert: ((aHost processes imageProcessesNaming: anImage) collect: [ :each | each pid ])
		equals: {aVm pid}.
	aVm kill.
	aFinderVm := aHost processes
			add: 'GlamorousToolkit'
			executable: '/Users/someone/GT Images/gt-1/GlamorousToolkit.app/Contents/MacOS/GlamorousToolkit'
			arguments: '/Users/someone/GT Images/gt-1/GlamorousToolkit.app/Contents/MacOS/GlamorousToolkit'.
	aFinderVm openFiles: {anImage fullName}.
	self
		assert: ((aHost processes imageProcessesNaming: anImage) collect: [ :each | each pid ])
		equals: {aFinderVm pid}.
	^ aHost processes imageProcessesNaming: anImage
]

{ #category : 'examples' }
GtLHostExamples >> theBytesOfAFolderAreReadThroughTheSystemsTool [
	"The bytes of a folder tree, as a copy's progress reads them, come from du (in kilobytes, so up to a kilobyte more per file), on a disk temp folder: a tree of a hundred thousand files is read in a fraction of the time the image takes."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.1 the bytes of a folder that a copy shows are read through the system''s tool'>
	| aFolder aBytes |
	Smalltalk os isWindows ifTrue: [ ^ nil ].
	aFolder := (FileLocator temp / ('gtl-bytes-' , UUID new asString36))
			asFileReference ensureCreateDirectory.
	^ [ (aFolder / 'inner') ensureCreateDirectory.
	aFolder / 'inner' / 'a.bin'
		writeStreamDo: [ :aStream | aStream nextPutAll: (String new: 5000 withAll: $a) ].
	aFolder / 'b.txt' writeStreamDo: [ :aStream | aStream nextPutAll: 'b' ].
	self
		assert: ((GtLHost current files apparentSizeCommandOf: aFolder) executable
				copyAfterLast: $/) = 'du'.
	aBytes := GtLHost current bytesIn: aFolder.
	self
		assert: (aBytes between: 5001 and: 5001 + (3 * 1024))
		description: [ aBytes printString ].
	self assert: aBytes \\ 1024 equals: 0.
	aBytes ] ensure: [ aFolder ensureDeleteAll ]
]

{ #category : 'examples' }
GtLHostExamples >> theProcessGroupOfThisImageIsNeverListed [
	"This image's process may be in a group whose leader is gone, as the shell that started it, or alive. A stop that names that group's id lists none of it, by a stored pid whose process is gone or by the live leader: the image never signals itself or the processes started with it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 the process group of this image is never listed as a group to stop, whoever led it'>
	| aProcesses anImage aSibling aLeader |
	aProcesses := GtLFakeProcesses new.
	anImage := (aProcesses
			reusePid: aProcesses currentProcessId
			name: 'GlamorousToolkit')
			processGroup: 3999;
			yourself.
	aSibling := (aProcesses add: 'sh' arguments: '/bin/sh start.sh')
			processGroup: 3999;
			yourself.
	self
		assert: (aProcesses
				groupMembersOf: (GtLProcessIdentity pid: 3999 startTime: 'Mon Dec 21 09:00:00 2026'))
				isEmpty.
	aLeader := (aProcesses reusePid: 3999 name: 'zsh')
			processGroup: 3999;
			yourself.
	self assert: (aProcesses groupMembersOf: aLeader asProcessIdentity) isEmpty.
	^ aProcesses
]

{ #category : 'examples' }
GtLHostExamples >> theSha256OfAFileIsComputedInTheImageOnEverySystem [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 the sha256 of a file is computed in the image, with no tool, the same on every system: the published digests of the empty text, of abc and of a million a (FIPS 180-2), and a file longer than one read of 1 MB gets the digest of its bytes'>
	| aRoot aLong theDigests |
	aRoot := FileSystem memory root.
	(aRoot / 'empty') ensureCreateFile.
	aRoot / 'abc' writeStreamDo: [ :aStream | aStream nextPutAll: 'abc' ].
	aRoot / 'million'
		binaryWriteStreamDo: [ :aStream | aStream nextPutAll: (ByteArray new: 1000000 withAll: $a asInteger) ].
	aLong := (1 to: 3 * GtLFileService sha256ChunkSize + 5)
			collect: [ :each | each \\ 251 ]
			as: ByteArray.
	aRoot / 'long' binaryWriteStreamDo: [ :aStream | aStream nextPutAll: aLong ].
	theDigests := {GtLHost macOS.
			GtLHost linux.
			GtLHost windows}
			collect: [ :aHost | 
				#('empty' 'abc' 'million' 'long')
					collect: [ :each | aHost files sha256Of: aRoot / each ] ].
	self assert: theDigests asSet size equals: 1.
	self
		assert: theDigests first
		equals: {'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855'.
				'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad'.
				'cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0'.
				(SHA256 new hashMessage: aLong) hex}.
	^ theDigests first
]

{ #category : 'examples' }
GtLHostExamples >> theSha256OfAFolderIsRefused [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 only a regular file has a sha256: a folder is refused at once, never read (a read of a folder answers no bytes and never ends)'>
	| aFolder aText |
	aFolder := (FileSystem memory root / 'a-folder') ensureCreateDirectory.
	aText := [ GtLHost macOS files sha256Of: aFolder.
		nil ] on: Error do: [ :anError | anError messageText ].
	self assert: aText equals: '/a-folder is not a regular file: it has no sha256'.
	self assert: (GtLHost macOS isFile: aFolder) not.
	^ aText
]

{ #category : 'examples' }
GtLHostExamples >> unknownSystemIsNeverTreatedAsPosix [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 a system the workbench does not know gets a host without capabilities, never POSIX: every intent is refused with its name'>
	| aHost |
	aHost := GtLHost forOSPlatform: GtLExampleOSPlatform new.
	self assert: aHost class equals: GtLUnknownHost.
	self assert: aHost capabilities isEmpty.
	self
		assert: (aHost refusalFor: #spawnDetached)
		equals: 'Starting a detached process is not built for Plan 9 yet: it needs process identity, detaching and tree termination'.
	self
		assert: ([ aHost processes identityOf: 1 ] on: GtLHostRefusal do: [ :aRefusal | aRefusal return: aRefusal messageText ])
		equals: 'Telling a process by its pid and start time is not built for Plan 9 yet: it needs process identity, detaching and tree termination'.
	self assert: (GtLHost forOSPlatform: OSPlatform current) class ~= GtLUnknownHost.
	^ aHost
]

{ #category : 'examples' }
GtLHostExamples >> windowsRefusesEveryIntentWithItsCapability [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 one rule in the host refuses an intent its system has not built: <intent label> is not built for <system name> yet: it needs <capability label>; Windows refuses every intent that needs a capability, macOS and Linux none'>
	| aWindows theRefusals |
	aWindows := GtLHost windows.
	self
		assert: (aWindows refusalFor: #startImage)
		equals: 'Starting an image is not built for Windows yet: it needs process identity, detaching and tree termination'.
	self
		assert: (aWindows refusalFor: #downloadFile)
		equals: 'Downloading a file is not built for Windows yet: it needs a shell and its commands'.
	self
		assert: (aWindows refusalFor: #cloneTree)
		equals: 'Copying a folder tree is not built for Windows yet: it needs a shell and its commands'.
	theRefusals := GtLHost intents keys asSortedCollection
			collect: [ :each | each -> (aWindows refusalFor: each) ].
	self assert: (theRefusals allSatisfy: [ :each | each value notNil ]).
	self
		assert: (GtLHost intents keys
				allSatisfy: [ :each | 
					(GtLHost macOS refusalFor: each) isNil
						and: [ (GtLHost linux refusalFor: each) isNil ] ]).
	self assert: (aWindows refusalFor: #rename) isNil.
	self
		assert: ({[ aWindows run: (GtLCommand executable: 'git' arguments: #('status')) ].
				[ aWindows files freeBytesAt: FileSystem memory root ].
				[ aWindows files
					linkCommandOf: FileSystem memory root / 'a'
					to: FileSystem memory root / 'b' ].
				[ aWindows files diskUsageCommandOf: FileSystem memory root ].
				[ aWindows shell ]}
				collect: [ :each | 
					[ each value.
					nil ]
						on: GtLHostRefusal
						do: [ :aRefusal | aRefusal return: aRefusal messageText ] ])
		equals: {'Running a command is not built for Windows yet: it needs a shell and its commands'.
				'Running a command is not built for Windows yet: it needs a shell and its commands'.
				'Linking a file is not built for Windows yet: it needs junctions or hard links'.
				'Running a command is not built for Windows yet: it needs a shell and its commands'.
				'Writing scripts and hook commands is not built for Windows yet: it needs a shell and its commands'}.
	self assert: (GtLHost windows isKindOf: GtLUnbuiltHost).
	self
		assert: (GtLHost forOSPlatform: GtLExampleOSPlatform new) class superclass
		equals: GtLUnbuiltHost.
	self
		assert: ([ (GtLFakeHost on: aWindows)
				spawn: (GtLCommand executable: 'gt' arguments: #()).

			nil ]
				on: GtLHostRefusal
				do: [ :aRefusal | aRefusal return: aRefusal messageText ])
		equals: 'Starting a detached process is not built for Windows yet: it needs process identity, detaching and tree termination'.
	^ theRefusals asArray
]
