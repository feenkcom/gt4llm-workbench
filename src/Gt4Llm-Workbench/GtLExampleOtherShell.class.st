"
I am the shell of GtLExampleOtherPlatform, shaped like PowerShell: words in double quotes, .ps1 wrappers without a #! line, $env: assignments, Get-Content for a prompt and a gtl-hook command for the hooks. Nothing I write names /bin/.
"
Class {
	#name : 'GtLExampleOtherShell',
	#superclass : 'GtLShellDialect',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'wrapper' }
GtLExampleOtherShell >> commandToRun: aWrapperFile [
	^ GtLCommand
		executable: 'pwsh'
		arguments: {'-File'.
				aWrapperFile fullName}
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
GtLExampleOtherShell >> wrapperContentsOf: aWrapperScript [
	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: 'Set-Location -LiteralPath ';
				nextPutAll: (self quoted: aWrapperScript folder fullName);
				lf.
			aWrapperScript unsetVariables
				do: [ :each | 
					aStream
						nextPutAll: 'Remove-Item Env:';
						nextPutAll: each;
						nextPutAll: ' -ErrorAction SilentlyContinue';
						lf ].
			aStream
				nextPutAll: (self readAndDeleteLinesOf: aWrapperScript environmentFile file).
			aWrapperScript lines
				do: [ :each | 
					aStream
						nextPutAll: each;
						lf ].
			aStream
				nextPutAll: '& ';
				nextPutAll: aWrapperScript commandLine;
				lf ]
]

{ #category : 'wrapper' }
GtLExampleOtherShell >> wrapperExtension [
	^ '.ps1'
]
