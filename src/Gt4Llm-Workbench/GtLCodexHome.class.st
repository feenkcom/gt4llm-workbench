"
I am a Codex home (CODEX_HOME, ~/.codex by default) as the workbench reads it: the rollouts of its conversations and the models Codex cached.

A rollout is Codex's transcript of a conversation, `sessions/YYYY/MM/DD/rollout-<time>-<id>.jsonl`. I find the rollout of a conversation id ({{gtMethod:GtLCodexHome>>#rolloutOf:}}, or only among the days of a run with rolloutOf:since:until:), and the session a run started in an agent folder, by its first record (session_meta), when no hook gave its id ({{gtMethod:GtLCodexHome>>#sessionStartedIn:since:until:excluding:}}). I read only file names and first records, through gt4llm's {{gtClass:GtLCodexSessionStore}} ({{gtMethod:GtLCodexHome>>#sessionStore}}), which also lists the conversations of the home for {{gtClass:GtLCodexHomeConversations}}. {{gtMethod:GtLCodexHome>>#cachedModelNames}} reads the models Codex lists in models_cache.json, as suggestions for the form.
"
Class {
	#name : 'GtLCodexHome',
	#superclass : 'Object',
	#instVars : [
		'directory'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLCodexHome class >> on: aDirectory [
	^ self new setDirectory: aDirectory
]

{ #category : 'reading' }
GtLCodexHome >> cachedModelNames [
	"The models Codex lists in models_cache.json (the slug of each), as suggestions: none without the file, or when it does not read as the cache Codex writes."

	| aFile aCache |
	aFile := directory / 'models_cache.json'.
	aFile isFile ifFalse: [ ^ #() ].
	aCache := [ GtLCanonicalJson readFile: aFile ]
			on: STONReaderError
			do: [ :anError | ^ #() ].
	aCache isDictionary ifFalse: [ ^ #() ].
	^ ((aCache at: 'models' ifAbsent: [ #() ])
		select: [ :each | each isDictionary ]
		thenCollect: [ :each | each at: 'slug' ifAbsent: [ each at: 'id' ifAbsent: [ nil ] ] ])
		select: [ :each | each isString and: [ each notEmpty ] ]
]

{ #category : 'reading' }
GtLCodexHome >> dayFoldersFrom: aStart to: anEnd [
	"Codex files a session under the local date it started, in its own zone; the day before the start and the day after the end are looked at too, for a clock or a time zone that differs (the image keeps the zone it started with), and at most the last week."

	^ self sessionStore dayFoldersFrom: aStart to: anEnd
]

{ #category : 'accessing' }
GtLCodexHome >> directory [
	^ directory
]

{ #category : 'views' }
GtLCodexHome >> gtHomeFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Codex home';
		priority: 5;
		question: 'Where is this Codex home, does it hold a configuration and a login, and which models does Codex list there?';
		items: [ {'Folder' -> directory.
				'config.toml' -> (directory / 'config.toml') exists.
				'Logged in (auth.json)' -> (directory / 'auth.json') exists.
				'Models listed' -> self cachedModelNames.
				'Rollouts' -> (directory / 'sessions')} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 180;
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		send: [ :each | each value ]
]

{ #category : 'printing' }
GtLCodexHome >> printOn: aStream [
	aStream
		nextPutAll: 'Codex home ';
		nextPutAll: directory fullName
]

{ #category : 'reading' }
GtLCodexHome >> rolloutFilesIn: aFolder [
	^ self sessionStore rolloutFilesIn: aFolder
]

{ #category : 'reading' }
GtLCodexHome >> rolloutOf: anId [
	"The rollout of the conversation, or nil; of several files (an older copy) the latest, by the time in its name."

	^ self sessionStore rolloutOf: anId
]

{ #category : 'reading' }
GtLCodexHome >> rolloutOf: anId in: theFiles [
	^ self sessionStore rolloutOf: anId in: theFiles
]

{ #category : 'reading' }
GtLCodexHome >> rolloutOf: anId since: aDateAndTime until: aNow [
	"The rollout of the conversation among those filed since aDateAndTime (dayFoldersFrom:to:), or nil: a conversation that waits for the rollout of a session it started looks only there, not through the whole home at every read."

	^ self sessionStore
		rolloutOf: anId
		since: aDateAndTime
		until: aNow
]

{ #category : 'reading' }
GtLCodexHome >> sessionStartedIn: aFolder since: aDateAndTime until: aNow excluding: aBlock [
	"The oldest top-level session whose session_meta names aFolder as its cwd and that started at aDateAndTime or later (with the clock margin), of an id aBlock does not exclude; nil while there is none. The oldest, so that two runs in one shared folder never take each other's ids: a later run's session started after this one's. Only rollouts changed since then are opened, each up to its session_meta."

	^ self sessionStore
		sessionStartedIn: aFolder
		since: aDateAndTime
		until: aNow
		excluding: aBlock
]

{ #category : 'accessing' }
GtLCodexHome >> sessionStore [
	"gt4llm's store of the home's sessions, not read yet: its lookups read only file names and first records; read lists the sessions (ids, titles, folders, update times)."

	^ GtLCodexSessionStore on: directory
]

{ #category : 'initialization' }
GtLCodexHome >> setDirectory: aDirectory [
	directory := aDirectory
]
