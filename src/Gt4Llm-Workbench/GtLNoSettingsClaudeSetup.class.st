"
I am None, the default Claude settings type: the workbench writes no Claude settings for the session.

The provider and the model are then those of the Claude folder's and the agent folder's own settings. I write no key and set no variable but CLAUDE_CONFIG_DIR for a chosen Claude folder. I inherit the workbench image's Claude login token, CLAUDE_CODE_OAUTH_TOKEN, when it has one ({{gtMethod:GtLNoSettingsClaudeSetup>>#addVariablesTo:}}), and list nothing when it has none or an empty one; while it is there it logs Claude Code in, so my notes name it, never its value, and I offer no login into my Claude folder ({{gtMethod:GtLNoSettingsClaudeSetup>>#offersLoginIn:}}). I remove none, so variables the agent inherits, such as CLAUDE_CODE_USE_BEDROCK, still reach Claude Code. I refuse nothing; my notes name the provider keys the agent folder's settings set ({{gtMethod:GtLNoSettingsClaudeSetup>>#notesIn:folder:}}). When I am the only type offered, the form shows the Claude folder alone. Without the token I offer the login into my Claude folder ({{gtClass:GtLClaudeLogin}}).

My name in the form and in the setting claudeSetupTypes and as a record type is none.
"
Class {
	#name : 'GtLNoSettingsClaudeSetup',
	#superclass : 'GtLClaudeSetup',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'form' }
GtLNoSettingsClaudeSetup class >> formLabel [
	<gtLWorkbenchFormChoice: 5>
	^ 'None: the Claude folder''s and the project''s own settings'
]

{ #category : 'persistence' }
GtLNoSettingsClaudeSetup class >> jsonType [
	^ 'none'
]

{ #category : 'constants' }
GtLNoSettingsClaudeSetup class >> loginTokenVariableName [
	^ 'CLAUDE_CODE_OAUTH_TOKEN'
]

{ #category : 'settings files' }
GtLNoSettingsClaudeSetup class >> providerKeyPaths [
	"The keys of a Claude settings file that choose the provider and its model."

	^ #(#('env' 'CLAUDE_CODE_USE_BEDROCK') #('env' 'CLAUDE_CODE_USE_VERTEX') #('env' 'AWS_PROFILE') #('env' 'AWS_REGION') #('env' 'ANTHROPIC_BASE_URL') #('env' 'ANTHROPIC_MODEL') #('model'))
]

{ #category : 'environment' }
GtLNoSettingsClaudeSetup >> addVariablesTo: anAgentEnvironment [
	"The wrapper unsets every CLAUDE_CODE_ variable of the workbench image, the login token included, so I ask for the token by name, when the workbench image has it. Only I do: Bedrock does not use it, and a gateway must not get it. A source the work session gives stays."

	super addVariablesTo: anAgentEnvironment.
	(anAgentEnvironment variables includesKey: self class loginTokenVariableName)
		ifFalse: [ anAgentEnvironment inheritWhenSet: self class loginTokenVariableName ]
]

{ #category : 'accessing' }
GtLNoSettingsClaudeSetup >> formChoice [
	^ #none
]

{ #category : 'testing' }
GtLNoSettingsClaudeSetup >> isLoggedInByTokenIn: aWorkbench [
	"Whether the workbench image's environment has the Claude login token, which then logs Claude Code in, whatever login the Claude folder has; an empty value is no token. Only the name and whether it is empty are read."

	^ aWorkbench notNil
		and: [ (aWorkbench system inheritedEnvironment
				at: self class loginTokenVariableName
				ifAbsent: [ '' ]) notEmpty ]
]

{ #category : 'testing' }
GtLNoSettingsClaudeSetup >> isWithoutSessionSettings [
	^ true
]

{ #category : 'accessing' }
GtLNoSettingsClaudeSetup >> loginOfferText [
	^ 'yes, unless the workbench image''s ' , self class loginTokenVariableName
		, ' logs Claude Code in'
]

{ #category : 'validating' }
GtLNoSettingsClaudeSetup >> notesIn: aWorkbench folder: anAgentFolderOrNil [
	"Never a refusal: the folder's settings may be written after Create, by the agent image or by the user. A new agent folder has nothing to note, so the default form stays quiet; that inherited variables still reach Claude Code, the Setup view says. The login token of the workbench image is named, never its value."

	| theTokenNotes theFound |
	theTokenNotes := (self isLoggedInByTokenIn: aWorkbench)
			ifTrue: [ {self class loginTokenVariableName
						, ' of the workbench image''s environment logs Claude Code in: the Claude folder needs no login of its own'} ]
			ifFalse: [ #() ].
	anAgentFolderOrNil ifNil: [ ^ theTokenNotes ].
	theFound := [ self providerKeysIn: anAgentFolderOrNil ]
			on: Error
			do: [ :anError | 
				^ theTokenNotes
					, {'the provider comes from the agent folder''s settings, which cannot be read: '
								, anError messageText} ].
	theFound
		ifEmpty: [ ^ theTokenNotes
				, {'the agent folder''s settings set no provider key yet: Claude Code uses its own defaults until the agent image or you write them'} ].
	^ theTokenNotes
		, {'the provider comes from the agent folder: '
					, (', ' join: (theFound collect: [ :each | each key , ' (' , each value , ')' ]))}
]

{ #category : 'testing' }
GtLNoSettingsClaudeSetup >> offersLogin [
	^ true
]

{ #category : 'testing' }
GtLNoSettingsClaudeSetup >> offersLoginIn: aWorkbench [
	"Not while the workbench image's login token logs Claude Code in (isLoggedInByTokenIn:)."

	^ (self isLoggedInByTokenIn: aWorkbench) not
]

{ #category : 'validating' }
GtLNoSettingsClaudeSetup >> providerKeysIn: anAgentFolder [
	"Key text -> where the folder sets it, for each provider key its settings files give."

	| aSettings |
	aSettings := anAgentFolder claudeSettings.
	^ self class providerKeyPaths
		inject: OrderedCollection new
		into: [ :theFound :theKeys | 
			(aSettings
				effectiveValueOf: (GtLClaudeSettingsEntry
						inFile: GtLClaudeSettingsEntry localFile
						keys: theKeys
						value: nil
						from: self originLabel))
				ifNotNil: [ :aFound | theFound add: ('.' join: theKeys) -> (aSettings describe: aFound) ].
			theFound ]
]

{ #category : 'accessing' }
GtLNoSettingsClaudeSetup >> shortLabel [
	^ 'no settings written'
]

{ #category : 'accessing' }
GtLNoSettingsClaudeSetup >> typeLabel [
	^ 'None'
]
