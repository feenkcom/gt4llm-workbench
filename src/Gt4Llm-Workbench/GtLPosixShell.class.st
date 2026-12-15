"
I am /bin/sh: words in single quotes, #!/bin/sh wrappers ending in .sh, export lines read with . and deleted, ""$(cat <file>)"" for a prompt, and a hook command that writes the hook's input with cat and mv.
"
Class {
	#name : 'GtLPosixShell',
	#superclass : 'GtLShellDialect',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'wrapper' }
GtLPosixShell >> commandToRun: aWrapperFile [
	^ GtLCommand executable: '/bin/sh' arguments: {aWrapperFile fullName}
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
	^ '''' , (aString copyReplaceAll: '''' with: '''\''''') , ''''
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
	^ '/bin/sh -c ''f="' , aRegistryPath , '/${GTL_WORKBENCH_LAUNCH_ID:-none}.'
		, anEventName , '.$(date +%s)-$$.json"; mkdir -p "' , aRegistryPath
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
GtLPosixShell >> wrapperContentsOf: aWrapperScript [
	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: '#!/bin/sh';
				lf;
				nextPutAll: 'cd ';
				nextPutAll: (self quoted: aWrapperScript folder fullName);
				nextPutAll: ' || exit 1';
				lf;
				nextPutAll: 'unset ';
				nextPutAll: (' ' join: aWrapperScript unsetVariables);
				lf;
				nextPutAll: (self readAndDeleteLinesOf: aWrapperScript environmentFile file).
			aWrapperScript lines
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ].
			aStream
				nextPutAll: 'exec ';
				nextPutAll: aWrapperScript commandLine;
				lf ]
]

{ #category : 'wrapper' }
GtLPosixShell >> wrapperExtension [
	^ '.sh'
]
