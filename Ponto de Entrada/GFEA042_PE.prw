#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} GFEA042
Ponto de Entrada em CLASSIFICACOES DE FRETE       
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 21/03/2026
			Implementado pois não possui PE no principal abrira quando visualizar, alterar
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function GFEA042()
Local _aArea        := GetArea()                                As Array
Local _aParam       := PARAMIXB                                 As Array
Local _oObjeto                                                  As Object
Local _cIdPonto                                                 As Character
Local _cIdModel                                                 As Character
Local _nOpc                                                     As Numeric
Local _xRet      := .T.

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
    	Case _cIdPonto == "FORMLINEPOS"		//Chamada na validação da linha do formulário		
    	Case _cIdPonto == "FORMLINEPOS"		//Chamada na validação da linha do formulário		
    	Case _cIdPonto == "MODELCOMMITTTS"	//Chamada após a gravação total do modelo e dentro da transação			
    	Case _cIdPonto == "MODELCOMMITNTTS" 	//Após a gravação total do modelo e fora da transação.
    	Case _cIdPonto == "FORMCOMMITTTSPRE"	//Chamada antes da gravação da tabela do formulário			
    	Case _cIdPonto == "FORMCOMMITTTSPOS"	//Chamada após a gravação da tabela do formulário			
    	Case _cIdPonto == "MODELCANCEL"		//Cancelamento			
    	Case _cIdPonto == "BUTTONBAR"		//Adicionar botao
            //Criar um botão na barra de botões da rotina
		    _xRet := {}
	        Aadd(_xRet, {"Audit Trail"	, "Audit Trail"		, {| |  U_ZGENAUDIT("GUB", GUB->(Recno())) 		}})	//Grupo de Aprovação             

    End Case

End Sequence
RestArea(_aArea)
Return _xRet



/*=====================================================================================
DAC - Denilso 	
ESTAVA FEITO COMO PE O MESMO É MVC E NÃO PODE SR CHAMADO DITERO EM VALIDAÇÃO NÃO ABRE ALTERNATIVA DECIDIDO DEIXAR COMENTADO 

Programa.:              GFEA0442
Autor....:              Nicolas
Data.....:              15/06/2024
Descricao / Objetivo:   PE p/ incluir opções em outras ações
Doc. Origem:            GFE - GAP032
Solicitante:            Cliente
Uso......:              CAOA
Obs......:              Chamar a função ZGFEF008.PRW que é do GAP032
Obs......:              
=====================================================================================
*/
/*
User Function GFEA0442()

Local aRotina
    
    // Posições do Array
    // 1. Nome da opção no menu   
    // 2. Nome da Rotina associada                                
    // 3. Usado pela rotina                                       
    // 4. Tipo de Operação a ser efetuada
    aRotina :=  {{"Alterar Peso de NF", "u_zMsg()", 0, 4}}
 
Return aRotina


User Function zMsg()
    Local aArea := FWGetArea()
    //Local nPosAtual := aArea[3] //Recno GW1 Posicionado.
    //Local nTipoDoc := ""
    Local aDadosGW1 := {} //[1] - recno, [2] Tipo documento, [3] Número documento
    Local cQry := " "
    Local cAliasTemp := GetNextAlias()
    AADD(aDadosGW1, aArea[3])
    
    //Garante posição do RECNO atual
    GW1->(DbGoTo(aDadosGW1[1]))//RECNO GW1
    
    AADD(aDadosGW1, GW1->GW1_CDTPDC) //[2] Tipo documento
    AADD(aDadosGW1, GW1->GW1_NRDC)   //[3] Número documento
    DBSelectArea("CKQ")
    CKQ->(DbSetOrder(1)) //CKQ_FILIAL + CKQ_MODELO + CKQ_TP_MOV + CKQ_IDERP
     
    cQry  := " SELECT CKQ_MODELO "                               + CRLF
    cQry  += "  , CKQ_NUMERO "                                   + CRLF
    cQry  += " FROM " + RetSqlName("CKQ") + " CKQ"               + CRLF
    cQry  += " WHERE CKQ_FILIAL = '" + FWxFilial('CKQ') + "' "   + CRLF
    cQry  += "  AND CKQ_MODELO = 'CCE' "                         + CRLF
    cQry  += "  AND CKQ_NUMERO = '" + aDadosGW1[3] +"' "         + CRLF
    cQry  += "  AND CKQ.D_E_L_E_T_ = ' ' "                       + CRLF
 
    DbUseArea(.T., "TOPCONN", TCGenQry(,,cQry), cAliasTemp, .T., .T.)
	DbSelectArea((cAliasTemp))
	(cAliasTemp)->(dbGoTop())
	
    
    If !(cAliasTemp)->(Eof())
        If Alltrim(aDadosGW1[2]) $ "NFS" .and. FindFunction("ZEXECVIEW")
            zExecView(aDadosGW1)
        Else
            MsgStop("Função não encontrada, contate ADM Sistemas.","Atenção.")
        EndIf
    Else
        MsgInfo("Carta de correção não enviada.","Atenção.")
    EndIF
     
    FwRestArea(aArea)
Return
 

Static Function zExecView(aDadosGW1)
    Local aArea     := GetArea()
    Local cFunBkp   := FunName()

    Default aDadosGW1 := {}

    SetFunName("ZGFEF008")
    
    DbSelectArea('SF2')
    DbSelectArea('GW8')
    
    If !empty(aDadosGW1) .and. SF2->(DbSeek(FWxFilial("SF2") + Alltrim(aDadosGW1[3]))) 
        //Índice[1] SF2 -> F2_FILIAL+F2_DOC+F2_SERIE+F2_CLIENTE+F2_LOJA+F2_FORMUL+F2_TIPO                                                                                                  
        //Chama o fonte MVC desejado com a operação indicada (4 - Alteração)
        FWExecView("Alterar peso cubado.", "ZGFEF008", 4)
    Else
        MsgStop("Número de documento não encontrado.","Atenção")
    EndIf

    SetFunName(cFunBkp)
    RestArea(aArea)

Return
*/
