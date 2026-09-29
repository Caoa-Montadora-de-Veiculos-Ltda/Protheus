#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} OMSA010
Ponto de Entrada em TABELA DE FRETES             
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 28/03/2026
			Implementado pois não possui PE no principal abrira quando visualizar, alterar
			Solicitado pelo Marcos pós vendas incluir tabela 012 na regra da 007
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function OMSA010()
Local _aArea        := GetArea()                                As Array
Local _aParam       := PARAMIXB                                 As Array
Local _oObjeto                                                  As Object
Local _cIdPonto                                                 As Character
Local _cIdModel                                                 As Character
Local _nOpc                                                     As Numeric
Local _xRet         := .T.
Local _nLinha       := 0

Begin Sequence

    If _aParam == NIL 
		Break
	Endif
	_oObjeto  	:= _aParam[1]	//Objeto do formulário ou do modelo, conforme o caso 
	_cIdPonto 	:= _aParam[2]	//ID do local de execução do ponto de entrada
    _cIdModel 	:= _aParam[3]	//ID do formulário
    _nOpc 	  	:= _oObjeto:GetOperation()
	_lIsGrid  	:= "GRID" $ _oObjeto:ClassName()
	_cClasse 	:= _oObjeto:ClassName()

	If _lIsGrid
		_nQtdLinhas := _oObjeto:GetQtdLine()
		_nLinha     := _oObjeto:nLine
	EndIf

    Do Case			

		Case _cIdPonto == "MODELVLDACTIVE"	//Chamada na ativação do modelo			
    	Case _cIdPonto == "MODELPRE"			//Chamada antes da alteração de qualquer campo do modelo			
    	Case _cIdPonto == "MODELPOS"			//Chamada na validação total do modelo	
    	Case _cIdPonto == "FORMPRE"			//Chamada antes da alteração de qualquer campo do formulário

    	Case _cIdPonto == "FORMPOS"			//Chamada na validação total do formulário
		    /*
            If _cIdPonto == "XXXX"           //Verifica o Model
				//Verifica se é Contrato
				If ... 	
				EndIf
			EndIf
            */
    	Case _cIdPonto == "FORMLINEPRE"		//Chamada na pré validação da linha do formulário			
		    nLinha     := _aParam[4]         // Número da linha posicionada
            cAction    := _aParam[5]          // Ação realizada ("DELETE", "INSERT", etc)
            
            // Se for exclusão de linha, não há necessidade de validar duplicidade
            If cAction != "DELETE"
                _xRet := ValidaDuplicidade(_oObjeto, _nLinha)
            EndIf	
	 
    	Case _cIdPonto == "FORMLINEPOS"		//Chamada na validação da linha do formulário
    	Case _cIdPonto == "MODELCOMMITTTS"	//Chamada após a gravação total do modelo e dentro da transação			
    	Case _cIdPonto == "MODELCOMMITNTTS" 	//Após a gravação total do modelo e fora da transação.
    	Case _cIdPonto == "FORMCOMMITTTSPRE"	//Chamada antes da gravação da tabela do formulário			
    	Case _cIdPonto == "FORMCOMMITTTSPOS"	//Chamada após a gravação da tabela do formulário			
    	Case _cIdPonto == "MODELCANCEL"		//Cancelamento			
    	Case _cIdPonto == "BUTTONBAR"		//Adicionar botao
            //Criar um botão na barra de botões da rotina
			_xRet := {}
	        Aadd(_xRet, {"Audit Trail Tabela"	, "Audit Trail Tabela de Preço"	, {| |  U_ZGENAUDIT("DA0", DA0->(Recno())) 		}})	//TRIBUTACOES ICMS     
			Aadd(_xRet, {"Audit Trail Itens"	, "Audit Trail Itens de Preço"	, {| |  U_ZOMSA010( "DA1", /*nReg*/ , _oObjeto) }})	//EXCECOES      
    End Case

End Sequence
RestArea(_aArea)
Return _xRet


Function U_ZOMSA010(_cTabela, _nRecno , _oObj)
Local _aCampos										As Array
Local _nLinha										As Numeric
Local _nPos											As Numeric
Local _cFilial										As Character
Local _cId											As Character	
Local _cCodTab										As Character
Local _cCodPro										As Character
Local _cItem 										As Character

Default _cTabela 	:= ""
Default _nRecno		:= 0

Begin Sequence
	If Empty(_cTabela)
		Break 
	Endif
	_nPos		:= 2
	_nLinha		:= _OOBJ:AALLSUBMODELS[_nPos]:NLINE	
	_cId 		:= _OOBJ:AALLSUBMODELS[_nPos]:CID
	_aCampos	:= _OOBJ:AALLSUBMODELS[_nPos]:ADATAMODEL[_nLinha][1][1]

	If _cTabela == "DA1"      
		_cFilial 		:= DA0->DA0_FILIAL 
		_cCodTab  		:= DA0->DA0_CODTAB 
		_cItem 			:= _aCampos[03] 
		_cCodPro		:= _aCampos[06] 
		If Empty(_cCodTab) .Or. Empty(_cItem) .Or. Empty(_cCodPro) 
			Break
		Endif 
		DA1->(DbSetOrder(2)) //DA1_FILIAL+DA1_CODPRO+DA1_CODTAB+DA1_ITEM   	
		If DA1->(DbSeek(_cFilial+_cCodPro+_cCodTab+_cItem))
			_nRecno := DA1->(Recno())
		Endif
	Endif
	U_ZGENAUDIT(_cTabela, _nRecno) 
End Sequence

Return Nil


Static Function ValidaDuplicidade(oFormGrid, nLinha)
    Local lRet       := .T.
	Local nI         := 0
    Local nTotalLin  := oFormGrid:Length() // Total de linhas na Grid
    Local oModel     := oFormGrid:GetModel() // Resgata o modelo de dados ativo
    Local cCodTab    := oModel:GetValue("DA0MASTER", "DA0_CODTAB") // Código da Tabela de Preço corrente (Cabeçalho)
    Local cProduto   := oFormGrid:GetValue("DA1_CODPRO") // Código do Produto inserido na linha atual
    //Local cItem      := oFormGrid:GetValue("DA1_ITEM")
    Local cQuery     := ""
    Local cAliasTmp  := GetNextAlias()

    // Valida apenas se o produto foi preenchido na linha
    If !Empty(cProduto) .And. !Empty(cCodTab) .And. (cCodTab = '007' .OR. cCodTab = '012')
        
        // 1. Validação no Banco de Dados (Evita duplicados já gravados anteriormente)
		cQuery := "	SELECT DA1_CODTAB AS TABELA, DA1_CODPRO AS CODIGO, COUNT(*) AS REGISTROS "
		cQuery += "	FROM " + RetSQLName("DA1") + " DA1 "
		cQuery += "	WHERE DA1.D_E_L_E_T_   = ' ' "
		cQuery += "		AND DA1.DA1_FILIAL = '" + xFilial("DA1") + "' "
		cQuery += "		AND DA1.DA1_CODTAB IN ('007','012') "
		cQuery += "		AND DA1.DA1_CODPRO = '" + cProduto + "'"		
		cQuery += "	GROUP BY DA1_CODTAB, DA1.DA1_CODPRO "
		
		
		//cQuery += "	HAVING COUNT(*) > 1 "
	    
        // Se já tiver um número de item na linha, ignora ele próprio para permitir alteração de preço
        //If !Empty(cItem)
        //    cQuery += "AND DA1_ITEM <> '" + cItem + "' "
        //EndIf

        MPSysOpenQuery(cQuery, cAliasTmp)

        If INCLUI .AND. !(cAliasTmp)->(EOF())
            MSGINFO("[OMSA010_DUPLIC produto]", + AllTrim(cProduto) + " já cadastrado inclua outro código.")
            lRet := .F.
        EndIf

        (cAliasTmp)->(dbCloseArea())

        // 2. Validação na própria GRID (Evita que o usuário insira o mesmo produto duas vezes em tela antes de salvar)
        If lRet
            For nI := 1 To nTotalLin
                // Ignora a linha em que o usuário está posicionado no momento e linhas deletadas pelo usuário
                If nI != nLinha .And. !oFormGrid:IsDeleted(nI)
                    // Compara o produto da linha varrida com o produto da linha corrente
                    If oFormGrid:GetValue("DA1_CODPRO", nI) == cProduto
                        Help("", 1, "OMSA010_GRID_DUP", Nil, "O produto [" + AllTrim(cProduto) + "] já foi inserido na linha " + AllTrim(Str(nI)) + " desta mesma tela.", 1, 0, Nil, Nil, Nil, Nil, Nil, {"Remova ou altere um dos itens repetidos."})
                        lRet := .F.
                        Exit
                    EndIf
                EndIf
            Next nI
        EndIf

    EndIf

Return lRet
