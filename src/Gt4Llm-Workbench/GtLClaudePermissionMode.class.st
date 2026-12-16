"
I am one permission mode of Claude Code with its two spellings: the one of the --permission-mode flag and the id the ACP adapter uses. The settings keep my key and ask me for the spelling each launch path needs. My class side is the catalogue (all, formChoices, named:, fromAcpId:).
"
Class {
	#name : 'GtLClaudePermissionMode',
	#superclass : 'Object',
	#instVars : [
		'key',
		'label',
		'cliName',
		'acpId',
		'description',
		'neverAsks'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'catalogue' }
GtLClaudePermissionMode class >> acceptEdits [
	^ self
		key: 'acceptEdits'
		label: 'Accept edits'
		cliName: 'acceptEdits'
		acpId: 'acceptEdits'
		description: 'Claude Code edits files without asking and asks before commands.'
]

{ #category : 'catalogue' }
GtLClaudePermissionMode class >> all [
	^ {self manual.
		self acceptEdits.
		self auto.
		self plan.
		self dontAsk.
		self bypassPermissions}
]

{ #category : 'catalogue' }
GtLClaudePermissionMode class >> auto [
	^ self
		key: 'auto'
		label: 'Auto'
		cliName: 'auto'
		acpId: 'auto'
		description: 'Claude Code decides with its safety checks when to ask.'
]

{ #category : 'catalogue' }
GtLClaudePermissionMode class >> bypassPermissions [
	^ (self
		key: 'bypassPermissions'
		label: 'Bypass permissions'
		cliName: 'bypassPermissions'
		acpId: 'bypassPermissions'
		description: 'Claude Code never asks; every tool runs.')
		beNeverAsking;
		yourself
]

{ #category : 'catalogue' }
GtLClaudePermissionMode class >> dontAsk [
	^ (self
		key: 'dontAsk'
		label: 'Don''t ask'
		cliName: 'dontAsk'
		acpId: 'dontAsk'
		description: 'Claude Code denies what it would ask for, without asking.')
		beNeverAsking;
		yourself
]

{ #category : 'catalogue' }
GtLClaudePermissionMode class >> formChoices [
	"The modes a person picks in the New session form; dontAsk and bypassPermissions only through the API."

	^ {self manual.
		self acceptEdits.
		self auto.
		self plan}
]

{ #category : 'catalogue' }
GtLClaudePermissionMode class >> fromAcpId: anAcpId [
	^ self all detect: [ :each | each acpId = anAcpId ] ifNone: [ nil ]
]

{ #category : 'catalogue' }
GtLClaudePermissionMode class >> fromKey: aKey [
	"A known mode, or one that keeps a key this manager does not know."

	^ (self named: aKey) ifNil: [ self unknown: aKey ]
]

{ #category : 'instance creation' }
GtLClaudePermissionMode class >> key: aKey label: aLabel cliName: aCliName acpId: anAcpId description: aDescription [
	^ self new
		setKey: aKey
		label: aLabel
		cliName: aCliName
		acpId: anAcpId
		description: aDescription
]

{ #category : 'catalogue' }
GtLClaudePermissionMode class >> manual [
	"The flag's spelling is the one claude --help documents; default is only its hidden alias, and the id the ACP adapter uses."

	^ self
		key: 'manual'
		label: 'Manual: ask before edits and commands'
		cliName: 'manual'
		acpId: 'default'
		description: 'Claude Code asks before it edits a file or runs a command.'
]

{ #category : 'catalogue' }
GtLClaudePermissionMode class >> named: aKey [
	^ self all detect: [ :each | each key = aKey ] ifNone: [ nil ]
]

{ #category : 'catalogue' }
GtLClaudePermissionMode class >> plan [
	^ self
		key: 'plan'
		label: 'Plan'
		cliName: 'plan'
		acpId: 'plan'
		description: 'Claude Code only reads and plans; it changes nothing.'
]

{ #category : 'catalogue' }
GtLClaudePermissionMode class >> unknown: aKey [
	"A key of a newer or edited descriptor: it runs as auto and keeps its key, so the settings' problems name it and nothing is lost when written back."

	^ self
		key: aKey
		label: 'Unknown mode ' , aKey printString , ' (runs as auto)'
		cliName: 'auto'
		acpId: 'auto'
		description: 'A mode this manager does not know; Claude Code gets auto.'
]

{ #category : 'comparing' }
GtLClaudePermissionMode >> = anObject [
	^ self class = anObject class and: [ key = anObject key ]
]

{ #category : 'accessing' }
GtLClaudePermissionMode >> acpId [
	^ acpId
]

{ #category : 'initialization' }
GtLClaudePermissionMode >> beNeverAsking [
	neverAsks := true
]

{ #category : 'accessing' }
GtLClaudePermissionMode >> cliName [
	^ cliName
]

{ #category : 'accessing' }
GtLClaudePermissionMode >> description [
	^ description
]

{ #category : 'comparing' }
GtLClaudePermissionMode >> hash [
	^ key hash
]

{ #category : 'testing' }
GtLClaudePermissionMode >> isKnown [
	^ (self class named: key) notNil
]

{ #category : 'accessing' }
GtLClaudePermissionMode >> key [
	^ key
]

{ #category : 'accessing' }
GtLClaudePermissionMode >> label [
	^ label
]

{ #category : 'testing' }
GtLClaudePermissionMode >> neverAsks [
	"Claude Code decides alone in such a mode: no permission prompt ever waits for a person."

	^ neverAsks = true
]

{ #category : 'printing' }
GtLClaudePermissionMode >> printOn: aStream [
	aStream nextPutAll: key
]

{ #category : 'initialization' }
GtLClaudePermissionMode >> setKey: aKey label: aLabel cliName: aCliName acpId: anAcpId description: aDescription [
	key := aKey.
	label := aLabel.
	cliName := aCliName.
	acpId := anAcpId.
	description := aDescription
]

{ #category : 'accessing' }
GtLClaudePermissionMode >> shortLabel [
	"The label without its explanation, as the header and the summaries show it: Manual, Accept edits, Auto."

	^ (self label copyUpTo: $:) trimBoth
]
