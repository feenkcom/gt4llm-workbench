"
I am the POSIX shell, /bin/sh, as the language of the scripts and command lines a host writes.

A word goes in single quotes, a quote inside it closes them, is escaped and opens them again ({{gtMethod:GtLPosixShell>>#quoted:}}). A wrapper script begins with `#!/bin/sh` and ends in .sh; the environment file is a list of export lines that the wrapper reads with `.` and deletes; a prompt is passed as `""$(cat <file>)""`; a hook command writes its input into the registry with cat and mv. Every line reads the same under dash, the /bin/sh of Debian and Ubuntu, as under bash, the /bin/sh of macOS.

A detached process gets a session of its own where the system has setsid, else a process group of its own ({{gtMethod:GtLPosixShell>>#detachedLineOf:}}), so a Ctrl-C or a hangup of the terminal that started GT does not reach it.
"
Class {
	#name : 'GtLPosixShell',
	#superclass : 'GtLShellDialect',
	#category : 'Gt4Llm-Host-Shell',
	#package : 'Gt4Llm-Host',
	#tag : 'Shell'
}

{ #category : 'commands' }
GtLPosixShell >> commandLineOf: aCommand [
	^ String
		streamContents: [ :aStream | 
			aStream nextPutAll: (self quoted: aCommand executable).
			aCommand arguments
				do: [ :each | 
					aStream
						space;
						nextPutAll: (self quoted: each) ] ]
]

{ #category : 'wrapper' }
GtLPosixShell >> commandToRun: aWrapperFile [
	^ GtLCommand executable: '/bin/sh' arguments: {aWrapperFile fullName}
]

{ #category : 'commands' }
GtLPosixShell >> detachedLineOf: aCommand [
	"A command that outlives its parent, in POSIX shell words that dash reads as bash does: a subshell that cd's, then execs env with the command and its log, and the pid echoed. The descriptors of the image are close-on-exec before the spawn (GtLPosixProcesses>>#markDescriptorsCloseOnExec), so the line closes none. The process gets a session of its own through setsid where the system has it (Linux), else a process group of its own (set -m, which bash, /bin/sh of macOS, honours): a Ctrl-C or a hangup of the terminal that started GT does not reach it, and its pid stays the subshell's."

	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: 'if command -v setsid > /dev/null 2>&1; then gtl_session=setsid; else gtl_session=; set -m 2> /dev/null; fi; ( '.
			aCommand workingDirectory
				ifNotNil: [ aStream
						nextPutAll: 'cd ';
						nextPutAll: (self quoted: aCommand workingDirectory fullName);
						nextPutAll: ' && ' ].
			aStream nextPutAll: 'exec $gtl_session /usr/bin/env'.
			aCommand removedVariables
				do: [ :each | 
					aStream
						nextPutAll: ' -u ';
						nextPutAll: each ].
			aCommand environment
				keysAndValuesDo: [ :aKey :aValue | 
					aStream
						space;
						nextPutAll: (self quoted: aKey , '=' , aValue) ].
			aStream
				space;
				nextPutAll: (self commandLineOf: aCommand).
			aStream
				nextPutAll: ' > ';
				nextPutAll: (self
						quoted: (aCommand logFile ifNil: [ '/dev/null' ] ifNotNil: [ :aFile | aFile fullName ])).
			aStream nextPutAll: ' 2>&1 < /dev/null ) > /dev/null 2>&1 & echo $!' ]
]

{ #category : 'commands' }
GtLPosixShell >> envPrefixOf: theEntries removing: theNames [
	| theWords |
	theWords := (theNames asArray collect: [ :each | '-u ' , each ])
			, (theEntries asArray collect: [ :each | each key , '=' , (self quoted: each value) ]).
	theWords ifEmpty: [ ^ '' ].
	^ 'env ' , (' ' join: theWords) , ' '
]

{ #category : 'environment file' }
GtLPosixShell >> environmentFileContentsOf: aDictionary [
	^ String
		streamContents: [ :aStream | 
			aDictionary
				keysAndValuesDo: [ :aName :aValue | 
					aStream
						nextPutAll: (self exportLine: aName value: aValue);
						lf ] ]
]

{ #category : 'wrapper' }
GtLPosixShell >> exitLineIfExists: aMarkerFile removing: aPidFile [
	^ 'if [ -e ' , (self quoted: aMarkerFile fullName) , ' ]; then rm -f '
		, (self quoted: aPidFile fullName) , '; exit 0; fi'
]

{ #category : 'wrapper' }
GtLPosixShell >> exportLine: aName value: aValue [
	^ 'export ' , aName , '=' , (self quoted: aValue)
]

{ #category : 'command lines' }
GtLPosixShell >> handRunLineOf: aCommandLine in: aFolderPathOrNil removing: theRemovedNames requiring: theNames [
	^ String
		streamContents: [ :aStream | 
			aFolderPathOrNil
				ifNotNil: [ aStream
						nextPutAll: 'cd ';
						nextPutAll: (self quoted: aFolderPathOrNil);
						nextPutAll: ' && ' ].
			(theRemovedNames isEmpty and: [ theNames isEmpty ])
				ifFalse: [ aStream nextPutAll: 'env'.
					theRemovedNames
						do: [ :each | 
							aStream
								nextPutAll: ' -u ';
								nextPutAll: each ].
					theNames
						do: [ :each | 
							aStream
								space;
								nextPutAll: (self requiredVariable: each) ].
					aStream space ].
			aStream nextPutAll: aCommandLine ]
]

{ #category : 'quoting' }
GtLPosixShell >> insideDoubleQuotes: aString [
	"aString as the shell reads it between double quotes."

	^ String
		streamContents: [ :aStream |
			aString
				do: [ :each |
					('\"$`' includes: each) ifTrue: [ aStream nextPut: $\ ].
					aStream nextPut: each ] ]
]

{ #category : 'quoting' }
GtLPosixShell >> insideSingleQuotes: aString [
	"aString as the shell reads it between single quotes: each quote ends them, is escaped, and opens them again."

	^ aString copyReplaceAll: '''' with: '''\'''''
]

{ #category : 'scripts' }
GtLPosixShell >> loginScriptSaying: aMessage running: aCommandLine [
	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: '#!/bin/sh';
				lf;
				nextPutAll: 'echo ';
				nextPutAll: (self quoted: aMessage);
				lf;
				nextPutAll: 'exec ';
				nextPutAll: aCommandLine;
				lf ]
]

{ #category : 'wrapper' }
GtLPosixShell >> pidLine: aPidFile [
	^ 'echo $$ > ' , (self quoted: aPidFile fullName)
]

{ #category : 'command lines' }
GtLPosixShell >> promptArgumentAfterOptionsFrom: aFile [
	^ '-- ' , (self promptArgumentFrom: aFile)
]

{ #category : 'command lines' }
GtLPosixShell >> promptArgumentFrom: aFile [
	^ '"$(cat ' , (self quoted: aFile fullName) , ')"'
]

{ #category : 'quoting' }
GtLPosixShell >> quoted: aString [
	^ '''' , (self insideSingleQuotes: aString) , ''''
]

{ #category : 'environment file' }
GtLPosixShell >> readAndDeleteLinesOf: aFile [
	| aQuotedName |
	aQuotedName := self quoted: aFile fullName.
	^ 'if [ -r ' , aQuotedName , ' ]; then . ' , aQuotedName , '; rm -f '
		, aQuotedName
		, '; else echo ''the agent environment file is missing'' >&2; exit 1; fi'
		, String lf
]

{ #category : 'hooks' }
GtLPosixShell >> registryHookCommandFor: anEventName registry: aRegistryPath [
	"The registry path is written for the double quotes of the inner script, then for the single quotes of the outer one, so that a path holding a quote, a dollar sign, a backtick or a backslash reaches the inner shell as it is."

	| aPath |
	aPath := self insideSingleQuotes: (self insideDoubleQuotes: aRegistryPath).
	^ '/bin/sh -c ''f="' , aPath , '/${GTL_WORKBENCH_LAUNCH_ID:-none}.'
		, anEventName , '.$(date +%s)-$$.json"; mkdir -p "' , aPath
		, '"; cat > "$f.tmp" && mv "$f.tmp" "$f"'''
]

{ #category : 'hooks' }
GtLPosixShell >> registryHookCommandFromEnvironmentFor: anEventName [
	^ '/bin/sh -c ''r="${' , self class registryVariableName
		, ':-}"; if [ -z "$r" ]; then cat > /dev/null; exit 0; fi; f="$r/${GTL_WORKBENCH_LAUNCH_ID:-none}.'
		, anEventName
		, '.$(date +%s)-$$.json"; mkdir -p "$r"; cat > "$f.tmp" && mv "$f.tmp" "$f"'''
]

{ #category : 'command lines' }
GtLPosixShell >> requiredVariable: aName [
	^ aName , '="${' , aName , ':?export ' , aName , ' first}"'
]

{ #category : 'wrapper' }
GtLPosixShell >> wrapperContentsIn: aFolder unsetting: theNames environmentFile: anEnvironmentFile lines: theLines commandLine: aCommandLine [
	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: '#!/bin/sh';
				lf;
				nextPutAll: 'cd ';
				nextPutAll: (self quoted: aFolder fullName);
				nextPutAll: ' || exit 1';
				lf;
				nextPutAll: 'unset ';
				nextPutAll: (' ' join: theNames);
				lf;
				nextPutAll: (self readAndDeleteLinesOf: anEnvironmentFile).
			theLines
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ].
			aStream
				nextPutAll: 'exec ';
				nextPutAll: aCommandLine;
				lf ]
]

{ #category : 'wrapper' }
GtLPosixShell >> wrapperExtension [
	^ '.sh'
]
