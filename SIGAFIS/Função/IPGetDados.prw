#include 'protheus.ch'

#Define POS_X3_VLDUSER 	6
#Define POS_X3_CAMPO	2
/*/{Protheus.doc} IPGetDados
(long_description)
@author tiago
@since 29/03/2018
@version 1.0
@example
(examples)
@see (links_or_references)
/*/
class IPGetDados 
	data oGetdados

	method new(oGetDados) constructor 
	method addLine()
	method delLine()
	method getValue()
	method setValue()
	method linhaOK()
	method unDelLine()
	method isDelLine()
	method isNotDelLine()
endclass
/*/{Protheus.doc} new
Metodo construtor da classe
@author Tiago Faria
@since 29/03/2018
@version undefined
@param oGetDados, object, objeto da classe MsGetDados
@type function
/*/
method new(oGetDados) class IPGetDados
	::oGetdados := oGetDados
return
/*/{Protheus.doc} addLine
Adiciona uma linha em branco no aCols, caso a linha atual esteja valida.
@author Tiago Faria
@since 29/03/2018
@version undefined

@type function
/*/
method addLine() class IPGetdados
	local lRet 		:= .f.
	
	if ::linhaOK()
		lRet := ::oGetdados:addLine()
	endif
return lRet
/*/{Protheus.doc} getValue
Recupera o valor de um campo do grid
@author Tiago Faria
@since 29/03/2018
@version undefined
@param cCampo, characters, ID do campo EXEMPLO: "C6_PRODUTO"
@param nLinha, numeric, Numero da linha que deseja retornar o conteudo do campo
@type function
/*/
method getValue(cCampo,nLinha) class IPGetDados
	local xValor	:= nil
	default nLinha	:= n
	cCampo := alltrim(cCampo)

	if type("M->"+cCampo) != "U"
		xValor:= M->&(cCampo)
	else
		xValor:= gdFieldGet(cCampo, nLinha,.T.,,aCols)
	endIf
return xValor

/*/{Protheus.doc} setValue
Atribui valor a um campo da grid
@author Tiago Faria
@since 29/03/2018
@version undefined
@param cCampo, characters, ID do campo
@param xValor, indefinido , Valor a ser atribuido no campo
@param nI, numeric, numero da linha para atribuir valor ao campo
@param aColsAux, array, array com as linhas da grid, valor default ACOLS
@type function
/*/
method setValue(cCampo, xValor,nI,aColsAux) class IPGetDados
	local nLinBk		:= 0
	local aArea			:= Lj7GetArea({"SB1"})
	local nPosCampo		:= 0
	local lRet			:= .t.
	local cReadVarBkp	:= readVar()
	local cValid		:= ""
	local lCabec 		:= .F.
	local xBkpVar		:= nil
	local lVarGrid		:= .f.
	default aColsAux	:= aCols
	default nI			:= n

	lCabec := nI == 0

	BEGIN SEQUENCE

		if lCabec
			xBkpVar 		:= M->&(cCampo)
			M->&(cCampo)	:= xValor
			cValid := getSX3Cache(cCampo,"X3_VALID")
			if !empty(cValid)
				cValid := alltrim(cValid) + " .and. "
			endif
			cValid += getSX3Cache(cCampo,"X3_VLDUSER")
		else
			if Type("M->" + cCampo) <> "U"
				xBkpVar := M->&(cCampo)
				lVarGrid := .t.
			endif
			M->&(cCampo) := xValor
			nPosCampo := aScan(aHeader,{|X|alltrim(X[POS_X3_CAMPO]) == alltrim(cCampo)})
			if nPosCampo > 0
				cValid := aHeader[nPosCampo,POS_X3_VLDUSER]
			endif 
		endif

		__readVar := "M->"+cCampo

		if !empty(cValid)
			if !&(cValid)
				BREAK
			endif
		endif

		if existTrigger(cCampo)
			if lCabec
				runTrigger(1,nil,nil,nil,PadR(cCampo,10, Space(1) ))
			else
				nLinBk		:= n
				n := nI
				RunTrigger(2,n,nil,nil,PadR(cCampo,10, Space(1) ))
				n := nLinBk
			endIf
		endIf	

		if !lCabec
			gdFieldPut(cCampo, xValor,nI,,aColsAux)
			if lVarGrid
				M->&(cCampo) := xBkpVar
			endif
		endif
		
		RECOVER
			lRet := .f.
		
	END SEQUENCE

	Lj7restArea(aArea)
	__readVar := cReadVarBkp
return lRet

/*/{Protheus.doc} delLine
Deleta a linha do grid
@author Tiago Faria
@since 02/04/2018
@version undefined
@param nLine, numeric, Numero da linha a ser deletada.
@type function
/*/
method delLine(nLine) class IPGetDados
	local lRet 		:= .f.
	local nLineBkp	:= n
	default nLine	:= n
	if nLine <= len(aCols) .and. nLine > 0
		n := nLine
		lRet := ::oGetdados:SuperDel()
		if lRet
			if MethIsMemberOf(::oGetDados,"delline",.t.)
				::oGetDados:delLine()
			else
				aCols[n][len(aCols[n])] := .t.
			endif
		endif
		n := nLineBkp
	endif
return lRet

/*/{Protheus.doc} linhaOK
Valida se a linha posicionada está com os dados preenchidos corretamente.
@author Tiago Faria
@since 05/04/2018
@version undefined

@type function
/*/
method linhaOK() class IPGetDados
	local cVldLinOK := ::oGetdados:cLinhaOK
	local lRet		:= .t.
	if !empty(cVldLinOK) .and. !("()" $ cVldLinOK)
		cVldLinOK := alltrim(cVldLinOK) + "(oGetDad)"
	endif
	
	lRet := !empty(cVldLinOK) .and. &(cVldLinOK)
	//lRet := ::oGetDados:linhaOK(.t.)
return lRet
/*/{Protheus.doc} unDelLine
Recupera a linha deletada do grid
@author Tiago Faria
@since 05/04/2018
@version undefined
@param nLine, numeric, Numero da linha a ser recuperada.
@type function
/*/
method unDelLine(nLine) class IPGetDados
	local lRet 		:= .t.
	default nLine	:= n
	
	if nLine <= len(aCols) .and. nLine > 0 .and. ::isDelLine()
		lRet := ::oGetdados:SuperDel()
		if lRet
			aCols[nLine][len(aCols[nLine])] := .f.
		endif
	endif
return lRet
/*/{Protheus.doc} isDelLine
Avalia se a linha do grid esta deletada ou não
@author Tiago Faria
@since 05/04/2018
@param nLine, numeric, Numero da linha a ser avaliada
@return lRet, logico, true linha está deletada false linha não esta deletada
@type function
/*/
method isDelLine(nLine) class IPGetDados
	local lRet 		:= .t.
	default nLine	:= n
	
	if nLine <= len(aCols) .and. nLine > 0 
		lRet := aCols[nLine][len(aCols[nLine])] 
	endif
return lRet

/*/{Protheus.doc} isDelLine
Avalia se a linha do grid não esta deletada
@author Tiago Faria
@since 05/04/2018
@param nLine, numeric, Numero da linha a ser avaliada
@return lRet, logico, true linha não está deletada false linha esta deletada
@type function
/*/
method isNotDelLine(nLine) class IPGetDados
return !::isDelLine(nLine)
