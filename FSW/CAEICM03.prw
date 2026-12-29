#INCLUDE "PROTHEUS.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE "PRTOPDEF.CH"
#INCLUDE "FONT.CH"

#DEFINE CR chr(13)+chr(10)

/*/{Protheus.doc} CAEICM03
	CAEICM03 - Validações adicionais para alteração do fornecedor
    https://tdn.totvs.com/pages/releaseview.action?pageId=6087594
	@type    function
	@author  Luciano Garcia
	@since   15/04/2025
	@history
	@return
/*/

User Function CAEICM03(cAlias, lMvc,xCampos, _cHist, _cChReg)

	LOCAL aCampos	:= {}
	LOCAL aAlt		:= {}
	LOCAL lVirtual	:= .T.
	LOCAL lRet		:= .T.
	LOCAL nAtual,nX := 0
	LOCAL nCont     := 0
	LOCAL _cNumero  := 0
	//	LOCAL cChave	:= "CAEICM03"
	//	LOCAL cCod     	:= SA2->A2_COD
	//	LOCAL cLoja    	:= SA2->A2_LOJA
	//	LOCAL cRazao   	:= ALLTRIM(SA2->A2_NOME)
	//	LOCAL cCNPJ    	:= SA2->A2_CGC
	//	LOCAL cAlias 	:= "SA2"

	//ALERT("ALERT-CAEICM03")

	aCampos := FWSX3Util():GetAllFields( cAlias , lVirtual )

	//Percorre todos os campos
	if lMvc
		//Percorre todos os campos
		FOR nAtual := 1 To Len(aCampos)
			//Pega o nome do campo atual
			cCampo := aCampos[nAtual]
			//Somente se o campo não FOR Virtual
			IF GetSX3Cache(cCampo, "X3_CONTEXT") != "V"
				IF ALLTRIM(&(cAlias+'->'+cCampo)) != Alltrim(omodel:getvalue("Z69MASTER",cCampo))
					aAdd(aAlt,{IdGrp,"",cCampo,&(cAlias+'->'+cCampo),Alltrim(omodel:getvalue("Z69MASTER",cCampo))})
				ENDIF
			ENDIF
		NEXT
	else
		FOR nAtual := 1 To Len(aCampos)
			//Pega o nome do campo atual
			cCampo := aCampos[nAtual]
			//Somente se o campo não FOR Virtual
			IF GetSX3Cache(cCampo, "X3_CONTEXT") != "V"
				//Se o campo salvo na tabela FOR dIFerente do da memória
				IF ALLTRIM(&(cAlias+'->'+cCampo)) != ALLTRIM(&("M->"+cCampo))
					IF &("M->"+cCampo) != NIL .AND. !EMPTY(ALLTRIM(&("M->"+cCampo))) //.AND. cCampo != "A2_IDHIST"
						aAdd(aAlt,{cCod,cLoja,cCampo,&(cAlias+'->'+cCampo),&("M->"+cCampo)})
					ENDIF
				ENDIF
			ENDIF
		NEXT
	ENDIF
	IF len(aAlt) > 0
		/*
		cMsg:= 'Registro Alterado: '
		cMsg+= ' --Codigo: ' 	+ cCod
		cMsg+= ' --Loja: '  	+ cLoja
		cmsg+= ' --Razao: ' 	+ cRazao
		cMsg+= ' --CNPJ ' 		+ cCNPJ
		*/
		_cNumero := GetSXENum("SZ0","Z0_ID")
		ConfirmSX8()
		FOR nX:=1 to len(aAlt)
			recLock('SZ0',.T.)
			SZ0->Z0_FILIAL:= xFilial('SZ0')
			SZ0->Z0_ID    := _cNumero
			SZ0->Z0_TAB   := cAlias
			SZ0->Z0_CHAVE := aAlt[nX][1]+aAlt[nX][2]
			SZ0->Z0_DATA  := date()
			SZ0->Z0_HORA  := time()
			SZ0->Z0_USER  := RetCodUsr()
			SZ0->Z0_NOME  := upper(UsrFullName(RetCodUsr()))
			SZ0->Z0_CAMPO := aAlt[nX][3]
			SZ0->Z0_ANTES := u_retValC(aAlt[nX][4])
			SZ0->Z0_DEPOIS:= u_retValC(aAlt[nX][5])
			SZ0->(msUnlock())
		NEXT
	else
		For nCont := 1 to len(xCampos)
			_cNumero := GetSXENum("SZ0","Z0_ID")
			ConfirmSX8() 
			recLock('SZ0',.T.) 
			SZ0->Z0_FILIAL:= xFilial('SZ0')
			SZ0->Z0_ID    := _cNumero
			SZ0->Z0_TAB   := cAlias
			SZ0->Z0_CHAVE := xCampos[nCont,3]
			SZ0->Z0_DATA  := date()
			SZ0->Z0_HORA  := time()
			SZ0->Z0_USER  := RetCodUsr()
			SZ0->Z0_NOME  := Capital(UsrFullName(RetCodUsr()))
			SZ0->Z0_CAMPO := xCampos[nCont,1]
			SZ0->Z0_ANTES := xCampos[nCont,4]
			SZ0->Z0_DEPOIS:= xCampos[nCont,5]
			SZ0->Z0_HIST  := _cHist
			SZ0->Z0_CHVREG:= _cChReg
			SZ0->(msUnlock())
		Next
	ENDIF

RETURN lRet
