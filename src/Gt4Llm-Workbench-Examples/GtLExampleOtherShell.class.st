"
I am the shell of {{gtClass:GtLExampleOtherHost}}, the client-shaped second host of the examples, shaped like PowerShell.

I am a {{gtClass:GtLShellDialect}} like {{gtClass:GtLPosixShell}}, but I write words in double quotes ({{gtMethod:GtLExampleOtherShell>>#quoted:}}), `.ps1` wrappers without a `#!` line ({{gtMethod:GtLExampleOtherShell>>#wrapperContentsIn:unsetting:environmentFile:lines:commandLine:}}), `$env:` assignments, Get-Content for a prompt read from a file, and a `gtl-hook` command for the hooks. Nothing I write names /bin/, so an example sees that every script and command line the workbench writes comes from its host's shell. Used through the host by {{gtClass:GtLWorkbenchHostExamples}}, and directly by {{gtMethod:GtLWorkbenchTraceExamples>>#commandViewOpensItsValuesAndShowsACopyableLine}} and {{gtMethod:GtLWorkbenchCodexExamples>>#codexPromptGoesAfterTheEndOfTheOptions}}.
"
Class {
	#name : 'GtLExampleOtherShell',
	#superclass : 'GtLShellDialect',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'commands' }
GtLExampleOtherShell >> commandLineOf: aCommand [
	^ '& ' , (' ' join: ({aCommand executable} , aCommand arguments collect: [ :each | self quoted: each ]))
]

{ #category : 'wrapper' }
GtLExampleOtherShell >> commandToRun: aWrapperFile [
	^ GtLCommand
		executable: 'pwsh'
		arguments: {'-File'.
				aWrapperFile fullName}
]

{ #category : 'commands' }
GtLExampleOtherShell >> detachedLineOf: aCommand [
	^ 'Start-Process -PassThru ' , (self commandLineOf: aCommand)
]

{ #category : 'commands' }
GtLExampleOtherShell >> envPrefixOf: theEntries removing: theNames [
	^ String
		streamContents: [ :aStream | 
			theNames do: [ :each | aStream nextPutAll: 'Remove-Item Env:' , each , '; ' ].
			theEntries
				do: [ :each | aStream nextPutAll: '$env:' , each key , '=' , (self quoted: each value) , '; ' ] ]
]

{ #category : 'environment file' }
GtLExampleOtherShell >> environmentFileContentsOf: aDictionary [
	^ String
		streamContents: [ :aStream | 
			aDictionary
				keysAndValuesDo: [ :aName :aValue | 
					aStream
						nextPutAll: (self exportLine: aName value: aValue);
						lf ] ]
]

{ #category : 'wrapper' }
GtLExampleOtherShell >> exitLineIfExists: aMarkerFile removing: aPidFile [
	^ 'if (Test-Path -LiteralPath ' , (self quoted: aMarkerFile fullName)
		, ') { Remove-Item -LiteralPath ' , (self quoted: aPidFile fullName)
		, '; exit 0 }'
]

{ #category : 'wrapper' }
GtLExampleOtherShell >> exportLine: aName value: aValue [
	^ '$env:' , aName , ' = ' , (self quoted: aValue)
]

{ #category : 'command lines' }
GtLExampleOtherShell >> handRunLineOf: aCommandLine in: aFolderPathOrNil removing: theRemovedNames requiring: theNames [
	^ String
		streamContents: [ :aStream | 
			aFolderPathOrNil
				ifNotNil: [ aStream
						nextPutAll: 'Set-Location -LiteralPath ';
						nextPutAll: (self quoted: aFolderPathOrNil);
						nextPutAll: '; ' ].
			theRemovedNames
				do: [ :each | 
					aStream
						nextPutAll: 'Remove-Item Env:';
						nextPutAll: each;
						nextPutAll: ' -ErrorAction SilentlyContinue; ' ].
			theNames
				do: [ :each | 
					aStream
						nextPutAll: 'if (-not $env:';
						nextPutAll: each;
						nextPutAll: ') { throw ''export ';
						nextPutAll: each;
						nextPutAll: ' first'' }; ' ].
			aStream
				nextPutAll: '& ';
				nextPutAll: aCommandLine ]
]

{ #category : 'scripts' }
GtLExampleOtherShell >> loginScriptSaying: aMessage running: aCommandLine [
	^ 'Write-Output ' , (self quoted: aMessage) , String lf , aCommandLine , String lf
]

{ #category : 'wrapper' }
GtLExampleOtherShell >> pidLine: aPidFile [
	^ '$PID | Out-File -LiteralPath ' , (self quoted: aPidFile fullName)
]

{ #category : 'command lines' }
GtLExampleOtherShell >> promptArgumentFrom: aFile [
	^ '(Get-Content -Raw -LiteralPath ' , (self quoted: aFile fullName) , ')'
]

{ #category : 'quoting' }
GtLExampleOtherShell >> quoted: aString [
	^ '"' , (aString copyReplaceAll: '"' with: '""') , '"'
]

{ #category : 'environment file' }
GtLExampleOtherShell >> readAndDeleteLinesOf: aFile [
	| aQuotedName |
	aQuotedName := self quoted: aFile fullName.
	^ 'if (Test-Path -LiteralPath ' , aQuotedName , ') { . ' , aQuotedName
		, '; Remove-Item -LiteralPath ' , aQuotedName
		, ' } else { Write-Error "the agent environment file is missing"; exit 1 }'
		, String lf
]

{ #category : 'hooks' }
GtLExampleOtherShell >> registryHookCommandFor: anEventName registry: aRegistryPath [
	^ 'gtl-hook ' , (self quoted: aRegistryPath) , ' ' , anEventName
]

{ #category : 'wrapper' }
GtLExampleOtherShell >> wrapperContentsIn: aFolder unsetting: theNames environmentFile: anEnvironmentFile lines: theLines commandLine: aCommandLine [
	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: 'Set-Location -LiteralPath ';
				nextPutAll: (self quoted: aFolder fullName);
				lf.
			theNames
				do: [ :each | 
					aStream
						nextPutAll: 'Remove-Item Env:';
						nextPutAll: each;
						nextPutAll: ' -ErrorAction SilentlyContinue';
						lf ].
			aStream
				nextPutAll: (self readAndDeleteLinesOf: anEnvironmentFile).
			theLines
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ].
			aStream
				nextPutAll: '& ';
				nextPutAll: aCommandLine;
				lf ]
]

{ #category : 'wrapper' }
GtLExampleOtherShell >> wrapperExtension [
	^ '.ps1'
]
