"
I am the rule for finding the programs the workbench and the agent images run by name: ps, git, kill, du, cp, df, ln, chmod, curl, wget, bsdtar, unzip and the Linux terminals. A few keep fixed paths on purpose: /bin/sh and /usr/bin/env, which every POSIX system has, and the macOS-only lsof, ditto and osascript; claude and codex are found by the shell of the launch wrapper. A host holds me and asks me through {{gtMethod:GtLHost>>#programNamed:usually:}}; its services never name a program's path themselves.

The rule ({{gtMethod:GtLProgramSearch>>#pathOf:usually:on:}}): the answer is an absolute path to an executable file ({{gtMethod:GtLHost>>#hasProgram:}}): the usual place the caller names while it is one, so a usual macOS or Linux runs the very programs it always ran, with the flags its commands pass (BSD cp -c and du -A on macOS), whatever the PATH puts first; else the first one of the program's name in a folder of the image's own PATH ({{gtMethod:GtLHost>>#imagePath}}), then of the login shell's PATH, as on NixOS and its sandboxes; else the usual place, where the command that needs it then says what is missing.

The login shell's PATH is read only when a program is neither at its usual place nor in a folder of the image's PATH, as a desktop may start the image with a shorter PATH than a terminal has ({{gtMethod:GtLProgramSearch>>#loginShellPathOn:}}):
- the shell prints its PATH on a line of its own after a marker ({{gtMethod:GtLProgramSearch class>>#commandToPrintThePathWith:}}, {{gtMethod:GtLProgramSearch class>>#pathInOutput:}}), so a line a login profile prints before or after it (a banner, ssh-agent's pid) is never taken for a program, and neither is an alias or a shell function, since no which runs;
- it runs through the host's processes service, so the host's gate and the fakes of examples hold for it: a read-only host runs no shell and keeps nothing; a fake host runs only the shell an example names ({{gtMethod:GtLFakeHost>>#loginShell:}});
- it is read once per image start and by one caller at a time: the others wait for it and take its answer; a read that failed (no PATH printed, or none within 10 seconds) is tried again by the first caller after {{gtMethod:GtLProgramSearch>>#timeToRetryAfterAFailure}}, five minutes.

{{gtExample:GtLHostExamples>>#aLoginProfileThatPrintsIsNoProgram|codeExpanded=false|previewExpanded=true|previewHeight=150}}
"
Class {
	#name : 'GtLProgramSearch',
	#superclass : 'Object',
	#instVars : [
		'lock',
		'loginShell',
		'loginShellPath',
		'readSession',
		'isReading',
		'failedAt',
		'timeToRetryAfterAFailure'
	],
	#category : 'Gt4Llm-Host-Host',
	#package : 'Gt4Llm-Host',
	#tag : 'Host'
}

{ #category : 'commands' }
GtLProgramSearch class >> commandToPrintThePathWith: aShellPath [
	"A login shell that prints its PATH on a line of its own, after pathMarker. csh and tcsh take -l only as their one flag, so they run without it and read their .cshrc; fish prints its PATH list joined with colons in double quotes, as the others print the variable."

	| aLine |
	aLine := 'echo "' , self pathMarker , '$PATH"'.
	^ GtLCommand
		executable: aShellPath
		arguments: (((aShellPath copyAfterLast: $/) endsWith: 'csh')
				ifTrue: [ {'-c'.
						aLine} ]
				ifFalse: [ {'-l'.
						'-c'.
						aLine} ])
]

{ #category : 'reading' }
GtLProgramSearch class >> pathInOutput: aString [
	"The PATH on the last line of aString that begins with pathMarker, or nil: the lines a profile prints before or after it (a banner, ssh-agent's pid) are passed over."

	| aLine |
	aLine := aString lines reverse
			detect: [ :each | each beginsWith: self pathMarker ]
			ifNone: [ ^ nil ].
	^ aLine allButFirst: self pathMarker size
]

{ #category : 'accessing' }
GtLProgramSearch class >> pathMarker [
	"Begins the line on which a login shell prints its PATH (commandToPrintThePathWith:), so that what its profile prints before or after that line is never taken for the PATH."

	^ 'gtl-login-shell-path='
]

{ #category : 'views' }
GtLProgramSearch >> gtLoginShellPathFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Login shell';
		priority: 10;
		question: 'Which login shell was read for its PATH in this image start, did the read fail, and which folders does a program look-up search after the usual place and the image''s own PATH?';
		items: [ {'Shell' -> (loginShell ifNil: [ 'none' ]).
				'Read'
					-> (self hasReadTheLoginShell
							ifTrue: [ failedAt
									ifNil: [ 'yes' ]
									ifNotNil: [ 'failed at ' , failedAt printString , '; tried again after '
											, self timeToRetryAfterAFailure printString ] ]
							ifFalse: [ 'not yet: only when a program is neither at its usual place nor in the image''s PATH' ])}
				, (self hasReadTheLoginShell
						ifTrue: [ ((loginShellPath ifNil: [ '' ]) substrings: ':')
								collect: [ :each | 'Folder' -> each ] ]
						ifFalse: [ #() ]) ];
		column: 'Item'
			text: [ :each | each key ]
			width: 80;
		column: 'Value' text: [ :each | each value ]
]

{ #category : 'accessing' }
GtLProgramSearch >> hasReadTheLoginShell [
	^ readSession == Smalltalk session
]

{ #category : 'initialization' }
GtLProgramSearch >> initialize [
	super initialize.
	lock := Mutex new
]

{ #category : 'testing' }
GtLProgramSearch >> isRetryDue [
	"Whether the last read of the login shell failed (it ran but gave no PATH) long enough ago to run it again."

	^ failedAt notNil
		and: [ DateAndTime now - failedAt >= self timeToRetryAfterAFailure ]
]

{ #category : 'accessing' }
GtLProgramSearch >> loginShell [
	"The login shell whose PATH I read last, or nil."

	^ loginShell
]

{ #category : 'reading' }
GtLProgramSearch >> loginShellPathOn: aHost [
	"The PATH of aHost's login shell, read once per image start, by one caller at a time, or nil: when aHost has no login shell, or the shell prints no PATH or does not end within 10 seconds. A read that failed so is tried again by the first caller after timeToRetryAfterAFailure. While it is read, a program the read itself needs (ps, to tell the shell's process) is looked for without it."

	^ lock
		critical: [ (isReading == true
				or: [ self hasReadTheLoginShell and: [ self isRetryDue not ] ])
				ifTrue: [ loginShellPath ]
				ifFalse: [ self readLoginShellPathOn: aHost ] ]
]

{ #category : 'finding' }
GtLProgramSearch >> pathOf: aName usually: aPathOrNil on: aHost [
	"The path of the program aName on aHost: aName itself when it is an absolute path to an executable file; else its usual place aPathOrNil while that is an executable file, so a usual macOS or Linux runs the very programs, and flags, it always ran; else the first executable file aName in a folder of aHost's own PATH (GtLHost>>#imagePath), then of its login shell's (loginShellPathOn:), as on NixOS; else aPathOrNil, where the command that needs it says what is missing. Only an absolute path to an executable file is an answer, never a line a shell printed, an alias or a shell function."

	(aHost isAbsolutePath: aName)
		ifTrue: [ ^ (aHost hasProgram: aName) ifTrue: [ aName ] ifFalse: [ aPathOrNil ] ].
	(aName isEmpty or: [ aName includes: $/ ]) ifTrue: [ ^ aPathOrNil ].
	(aPathOrNil notNil and: [ aHost hasProgram: aPathOrNil ])
		ifTrue: [ ^ aPathOrNil ].
	^ (self
		program: aName
		inFoldersOf: aHost imagePath
		on: aHost)
		ifNil: [ (self
				program: aName
				inFoldersOf: (self loginShellPathOn: aHost)
				on: aHost) ifNil: [ aPathOrNil ] ]
]

{ #category : 'finding' }
GtLProgramSearch >> program: aName inFoldersOf: aPathStringOrNil on: aHost [
	"The first executable file aName in the absolute folders of a PATH value, or nil; an empty or relative entry (the current folder) is passed over."

	aPathStringOrNil ifNil: [ ^ nil ].
	(aPathStringOrNil substrings: ':')
		do: [ :aFolder | 
			| aPath |
			(aHost isAbsolutePath: aFolder)
				ifTrue: [ aPath := (aFolder endsWith: '/')
							ifTrue: [ aFolder , aName ]
							ifFalse: [ aFolder , '/' , aName ].
					(aHost hasProgram: aPath) ifTrue: [ ^ aPath ] ] ].
	^ nil
]

{ #category : 'reading' }
GtLProgramSearch >> readLoginShellPathOn: aHost [
	"A read-only host may not run a shell (GtLHost>>#change:do:): it reads none and keeps nothing, so its writable host still reads it. A shell that runs and gives no PATH is a failure, tried again later (isRetryDue)."

	| aShell aPath aResult |
	aShell := aHost loginShellProgram.
	aShell
		ifNotNil: [ isReading := true.
			[ aResult := [ [ aHost processes
					runCapturing: (self class commandToPrintThePathWith: aShell)
					timeout: 10 seconds ] on: GtLReadOnlyHostRefusal do: [ :aRefusal | ^ nil ] ]
					on: Error
					do: [ :anError | anError return: nil ] ] ensure: [ isReading := false ].
			aPath := aResult ifNotNil: [ self class pathInOutput: aResult output ] ].
	loginShell := aShell.
	loginShellPath := aPath.
	failedAt := (aShell notNil and: [ aPath isNil ]) ifTrue: [ DateAndTime now ].
	readSession := Smalltalk session.
	^ aPath
]

{ #category : 'accessing' }
GtLProgramSearch >> timeToRetryAfterAFailure [
	"How long a failed read of the login shell is kept before a caller runs the shell again: five minutes, so that a profile that was slow once (a keychain prompt, an environment manager's first start) is not given up for the whole image start, and one that always fails runs at most once per five minutes."

	^ timeToRetryAfterAFailure ifNil: [ 5 minutes ]
]

{ #category : 'accessing' }
GtLProgramSearch >> timeToRetryAfterAFailure: aDuration [
	timeToRetryAfterAFailure := aDuration
]
