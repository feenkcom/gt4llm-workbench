"
I am the rule that says which GT release a new agent image downloads: the latest release ({{gtMethod:GtLReleaseChoice class>>#latest}}), this workbench image's own ({{gtMethod:GtLReleaseChoice class>>#workbenchImage}}), a fixed tag ({{gtMethod:GtLReleaseChoice class>>#tag:}}), or whatever the workbench setting GT release of new agent images says ({{gtMethod:GtLReleaseChoice class>>#workbenchSetting}}, {{gtMethod:GtLWorkbenchSettings>>#releaseOfNewImages}}), which the built-in profiles name. Each kind is a subclass of mine that holds its own key, labels and rule; {{gtMethod:GtLReleaseChoice class>>#kinds}} lists them in the order the New session form offers them ({{gtMethod:GtLReleaseChoice class>>#formChoices}}).

A {{gtClass:GtLReleaseImageSource}} holds me. I am resolved to a tag only when asked, in the spec of Create ({{gtMethod:GtLWorkSessionRequest>>#spec}}), so a profile or a kept draft never holds an old tag:
- {{gtMethod:GtLReleaseChoice>>#resolveIn:do:}}, answered by each kind, is the one rule: a fixed tag is the one named; latest is the tag the look-up found on GitHub ({{gtClass:GtLLatestGtRelease}}), and while there is none this workbench image's release; this image's release is the one of its GT ({{gtClass:GtLWorkbenchImageGtBase}}), unknown for a GT that knows no release;
- {{gtMethod:GtLReleaseImageSource>>#captionIn:}} and {{gtMethod:GtLReleaseChoice>>#notesIn:}} say which tag that is and where it comes from, for the New session form, listProfiles and the request's notes, with one wording of a latest release that is not known ({{gtMethod:GtLReleaseChoice>>#latestNotKnownIn:}}) and one of a rule that gives no tag ({{gtMethod:GtLReleaseChoice class>>#nothingKnownText}}).

{{gtMethod:GtLReleaseChoice class>>#fromText:}} reads the form's box, launchWorkSession's releaseTag and the setting the same way: latest, workbenchImage, a tag, or empty for the setting.
"
Class {
	#name : 'GtLReleaseChoice',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'kinds' }
GtLReleaseChoice class >> formChoices [
	"For the New session form's toggles: each kind's key and label."

	^ self kinds collect: [ :each | each key -> each formLabel ]
]

{ #category : 'kinds' }
GtLReleaseChoice class >> formLabel [
	^ self subclassResponsibility
]

{ #category : 'persistence' }
GtLReleaseChoice class >> fromSpecKind: aStringOrNil tag: aTagOrNil [
	"As a spec records me (GtLReleaseImageSource>>#writeSpecParametersTo:); a spec without a kind names a fixed tag."

	^ (self kinds
		detect: [ :each | each key asString = aStringOrNil ]
		ifNone: [ GtLFixedTagReleaseChoice ]) withTag: aTagOrNil
]

{ #category : 'instance creation' }
GtLReleaseChoice class >> fromText: aString [
	"The text a user, a script or launchWorkSession gives: latest, workbenchImage (or workbench image), a tag, or empty for the workbench setting."

	| aText |
	aText := aString trimBoth.
	aText ifEmpty: [ ^ self workbenchSetting ].
	^ (self kinds
		detect: [ :each | each textNames includes: aText asLowercase ]
		ifNone: [ ^ self tag: aText ]) new
]

{ #category : 'kinds' }
GtLReleaseChoice class >> key [
	^ self subclassResponsibility
]

{ #category : 'kinds' }
GtLReleaseChoice class >> kindNamed: aKey [
	^ self kinds detect: [ :each | each key = aKey ]
]

{ #category : 'kinds' }
GtLReleaseChoice class >> kinds [
	"The kinds of rule, in the order the New session form offers them."

	^ {GtLSettingReleaseChoice.
		GtLLatestReleaseChoice.
		GtLWorkbenchImageReleaseChoice.
		GtLFixedTagReleaseChoice}
]

{ #category : 'instance creation' }
GtLReleaseChoice class >> latest [
	^ GtLLatestReleaseChoice new
]

{ #category : 'texts' }
GtLReleaseChoice class >> nothingKnownText [
	"The one text of a rule that gives no tag, for the form, listProfiles and the request's problems."

	^ 'neither the latest GT release nor this workbench image''s release is known: name a release tag'
]

{ #category : 'instance creation' }
GtLReleaseChoice class >> tag: aString [
	^ GtLFixedTagReleaseChoice withTag: aString
]

{ #category : 'kinds' }
GtLReleaseChoice class >> textNames [
	"The texts that name my kind in fromText:, in lowercase; a fixed tag is any other text."

	^ #()
]

{ #category : 'instance creation' }
GtLReleaseChoice class >> withTag: aTagOrNil [
	"A rule of my kind; only a fixed tag keeps aTagOrNil: as a spec records a rule, and the form's Fixed tag accepts the tag shown."

	^ self new
]

{ #category : 'instance creation' }
GtLReleaseChoice class >> workbenchImage [
	^ GtLWorkbenchImageReleaseChoice new
]

{ #category : 'instance creation' }
GtLReleaseChoice class >> workbenchSetting [
	^ GtLSettingReleaseChoice new
]

{ #category : 'comparing' }
GtLReleaseChoice >> = anObject [
	self == anObject ifTrue: [ ^ true ].
	^ self class = anObject class and: [ self tag = anObject tag ]
]

{ #category : 'resolving' }
GtLReleaseChoice >> captionOfTag: aTagOrNil origin: anOrigin in: aWorkbench [
	"Which tag Create takes now and where it is known from, for the New session form and listProfiles (GtLReleaseImageSource>>#captionIn:)."

	| aText |
	aText := aTagOrNil
			ifNil: [ (self effectiveIn: aWorkbench) isFixedTag
					ifTrue: [ (GtLReleaseImageSource problemsOfTag: nil) first , ', not older than '
							, GtLReleaseImageSource oldestSupportedTag ]
					ifFalse: [ self class nothingKnownText ] ]
			ifNotNil: [ aTagOrNil , ': ' , (self originTextOf: anOrigin in: aWorkbench) ].
	^ self followsTheSetting
		ifTrue: [ aText , ' (follows the workbench setting: '
				, (self effectiveIn: aWorkbench) label , ')' ]
		ifFalse: [ aText ]
]

{ #category : 'resolving' }
GtLReleaseChoice >> effectiveIn: aWorkbench [
	"The choice that decides: the workbench setting's when I follow it, else myself."

	^ self
]

{ #category : 'testing' }
GtLReleaseChoice >> followsTheSetting [
	^ false
]

{ #category : 'views' }
GtLReleaseChoice >> gtChoiceFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Choice';
		priority: 5;
		question: 'Which GT release does a new agent image take by this choice, and how is it stored?';
		items: [ {'Kind' -> self class formLabel.
				'Tag'
					-> (self tag
							ifNil: [ 'resolved in the spec at Create; a kept draft keeps the rule' ]).
				'In settings.json' -> (self jsonValue ifNil: [ 'not stored: the default' ]).
				'In a spec (follows)' -> self specKind} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 160;
		column: 'Value' text: [ :each | each value asString ]
]

{ #category : 'comparing' }
GtLReleaseChoice >> hash [
	^ self class hash bitXor: self tag hash
]

{ #category : 'testing' }
GtLReleaseChoice >> isFixedTag [
	^ false
]

{ #category : 'testing' }
GtLReleaseChoice >> isLatest [
	^ false
]

{ #category : 'converting' }
GtLReleaseChoice >> jsonValue [
	"As the setting GT release of new agent images stores me: latest, workbenchImage or the tag."

	^ self key asString
]

{ #category : 'accessing' }
GtLReleaseChoice >> key [
	^ self class key
]

{ #category : 'printing' }
GtLReleaseChoice >> label [
	^ self subclassResponsibility
]

{ #category : 'resolving' }
GtLReleaseChoice >> latestNotKnownIn: aWorkbench [
	"The one wording of a latest release that is not known, with why: being looked up, the failure of the last look-up, or not looked up yet."

	| aLatest |
	aLatest := aWorkbench system latestGtRelease.
	^ 'the latest GT release is not known ('
		, (aLatest isRefreshing
				ifTrue: [ 'being looked up' ]
				ifFalse: [ aLatest failure ifNil: [ 'not looked up yet' ] ]) , ')'
]

{ #category : 'resolving' }
GtLReleaseChoice >> notesIn: aWorkbench [
	"What a request tells without refusing Create: the latest release is not known, so a new image gets this workbench image's; that release is the one a development build came after. The New session form shows them in the release's caption instead (GtLImageFieldElement>>#notesItShowsOf:)."

	^ self
		resolveIn: aWorkbench
		do: [ :aTag :anOrigin | 
			anOrigin = #workbenchImage
				ifFalse: [ #() ]
				ifTrue: [ ((self effectiveIn: aWorkbench) isLatest
						ifTrue: [ {(self latestNotKnownIn: aWorkbench) , ': the new image gets ' , aTag
									, ', this workbench image''s release'} ]
						ifFalse: [ #() ])
						, (aWorkbench system workbenchImageGtBase isDevelopmentBuild
								ifTrue: [ {'this workbench image is a development build after ' , aTag
											, ': the new image gets the release ' , aTag
											, ', whose code may differ'} ]
								ifFalse: [ #() ]) ] ]
]

{ #category : 'private' }
GtLReleaseChoice >> originTextOf: anOrigin in: aWorkbench [
	"The texts of where a tag is known from (GtLReleaseImageSource>>#origin)."

	| aLatest aText |
	anOrigin = #typed ifTrue: [ ^ 'a fixed tag, typed' ].
	anOrigin = #accepted
		ifTrue: [ ^ 'a fixed tag, the one shown when Fixed tag was chosen' ].
	anOrigin = #named
		ifTrue: [ ^ 'a fixed tag of the request (its profile, a script or launchWorkSession)' ].
	anOrigin = #spec ifTrue: [ ^ 'a fixed tag of the spec' ].
	anOrigin = #setting ifTrue: [ ^ 'the tag of the workbench setting' ].
	aLatest := aWorkbench system latestGtRelease.
	anOrigin = #github
		ifTrue: [ ^ 'the latest release on GitHub, looked up '
				, (aLatest timeTextOf: aLatest fetchedAt) ].
	aText := (self effectiveIn: aWorkbench) isLatest
			ifTrue: [ (self latestNotKnownIn: aWorkbench) , ', so this workbench image''s release' ]
			ifFalse: [ 'this workbench image''s release' ].
	^ aWorkbench system workbenchImageGtBase isDevelopmentBuild
		ifTrue: [ aText , ' (this image is a development build after it)' ]
		ifFalse: [ aText ]
]

{ #category : 'printing' }
GtLReleaseChoice >> printOn: aStream [
	aStream
		nextPutAll: 'GT release: ';
		nextPutAll: self label
]

{ #category : 'resolving' }
GtLReleaseChoice >> resolveIn: aWorkbench do: aBlock [
	"aBlock gets the tag a new agent image downloads now and where it is known from (GtLReleaseImageSource>>#origin): #github, #workbenchImage (also while the latest release is not known), #setting (a tag the workbench setting names) or #named (my own fixed tag; its source may know better). Both are nil while no tag is known."

	^ self subclassResponsibility
]

{ #category : 'converting' }
GtLReleaseChoice >> specKind [
	"As a spec records me: latest, workbenchImage, setting or tag."

	^ self key asString
]

{ #category : 'accessing' }
GtLReleaseChoice >> tag [
	"The fixed tag; nil for a rule."

	^ nil
]

{ #category : 'resolving' }
GtLReleaseChoice >> tagIn: aWorkbench [
	^ self resolveIn: aWorkbench do: [ :aTag :anOrigin | aTag ]
]

{ #category : 'private' }
GtLReleaseChoice >> workbenchImageReleaseIn: aWorkbench do: aBlock [
	| aTag |
	aTag := aWorkbench system workbenchImageGtBase version.
	^ aBlock value: aTag value: (aTag ifNotNil: [ #workbenchImage ])
]
