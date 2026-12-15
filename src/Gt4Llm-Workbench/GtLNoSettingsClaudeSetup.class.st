"
I am None (the choice #none): the workbench writes no Claude settings for the session, so the settings of the Claude folder and of the project, the agent folder, decide the provider. I write no key, set no variable but the Claude folder's, remove none (variables the agent inherits, such as CLAUDE_CODE_USE_BEDROCK, still reach it) and refuse nothing; my notes name the provider keys the agent folder sets. My JSON type, and my name in the setting claudeSignInTypes of settings.json, stay agentFolder, which older session images and managers know; the older type plain reads as me with its folder. I offer the login into my Claude folder.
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
	^ 'agentFolder'
]

{ #category : 'persistence' }
GtLNoSettingsClaudeSetup class >> jsonTypeAliases [
	"The type plain ran Claude Code on its own Claude folder with Bedrock turned off; it reads as me with its folder, the folder's settings deciding the provider."

	^ #('plain')
]

{ #category : 'sign-in types' }
GtLNoSettingsClaudeSetup class >> offerSettingName [
	"My JSON type, which older managers offer as None: a manager with older code reading the same settings.json still offers me."

	^ self jsonType
]

{ #category : 'settings files' }
GtLNoSettingsClaudeSetup class >> providerKeyPaths [
	"The keys of a Claude settings file that choose the provider and its model."

	^ #(#('env' 'CLAUDE_CODE_USE_BEDROCK') #('env' 'CLAUDE_CODE_USE_VERTEX') #('env' 'AWS_PROFILE') #('env' 'AWS_REGION') #('env' 'ANTHROPIC_BASE_URL') #('env' 'ANTHROPIC_MODEL') #('model'))
]

{ #category : 'accessing' }
GtLNoSettingsClaudeSetup >> formChoice [
	^ #none
]

{ #category : 'testing' }
GtLNoSettingsClaudeSetup >> isWithoutSessionSettings [
	^ true
]

{ #category : 'validating' }
GtLNoSettingsClaudeSetup >> notesIn: aWorkbench folder: anAgentFolderOrNil [
	"Never a refusal: the folder's settings may be written after Create, by the session image or by the user. A new agent folder has nothing to note, so the default form stays quiet; that inherited variables still reach Claude Code, the Setup view says."

	| theFound |
	anAgentFolderOrNil ifNil: [ ^ #() ].
	theFound := [ self providerKeysIn: anAgentFolderOrNil ]
			on: Error
			do: [ :anError | 
				^ {'the provider comes from the agent folder''s settings, which cannot be read: '
						, anError messageText} ].
	theFound
		ifEmpty: [ ^ {'the agent folder''s settings set no provider key yet: Claude Code uses its own defaults until the session image or you write them'} ].
	^ {'the provider comes from the agent folder: '
			, (', ' join: (theFound collect: [ :each | each key , ' (' , each value , ')' ]))}
]

{ #category : 'testing' }
GtLNoSettingsClaudeSetup >> offersLogin [
	^ true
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
