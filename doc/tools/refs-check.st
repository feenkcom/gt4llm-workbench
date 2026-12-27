"Checks the references refs.py extracted ({{IN}}, tab separated: file, class, selector, kind) in this image; writes the unresolved ones to {{OUT}}: kind, why, class>>selector, file. Uses Symbol findInterned: so it makes no symbol."
| lines out bad |
bad := OrderedCollection new.
lines := '{{IN}}' asFileReference contents lines reject: [ :each | each isEmpty ].
lines do: [ :each |
	| parts aFile aClassName aSelector aKind isMeta aClass aSymbol |
	parts := each substrings: (String with: Character tab).
	aFile := parts first. aClassName := parts second. aSelector := parts third. aKind := parts fourth.
	isMeta := aClassName endsWith: ' class'.
	isMeta ifTrue: [ aClassName := aClassName allButLast: 6 ].
	aClass := Smalltalk globals at: (Symbol findInterned: aClassName) ifAbsent: [ nil ].
	(aClass isNil or: [ aClass isBehavior not ])
		ifTrue: [ bad add: aKind , ' noclass ' , parts second , '>>' , aSelector , ' | ' , aFile ]
		ifFalse: [
			isMeta ifTrue: [ aClass := aClass class ].
			aSymbol := Symbol findInterned: aSelector.
			(aSymbol notNil and: [ (aClass lookupSelector: aSymbol) notNil ])
				ifFalse: [ bad add: aKind , ' nosel ' , parts second , '>>' , aSelector , ' | ' , aFile ] ] ].
'{{OUT}}' asFileReference ensureDelete; writeStreamDo: [ :s | bad do: [ :b | s nextPutAll: b; lf ] ].
'checked ' , lines size printString , ' unresolved ' , bad size printString
