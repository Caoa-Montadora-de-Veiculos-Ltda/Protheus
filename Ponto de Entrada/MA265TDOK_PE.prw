#Include "Protheus.CH"
#include "totvs.ch"
/*/{Protheus.doc} 	MA265TDOK
	         		Ponto de entrada do ACOLS do grid da rotina MATA265
			 		Validações solicitadas por Evandro
	@type    		User Function
	@author  		DAC - Denlso 
	@since   		15/09/2026
	@history 		Usado para gravar dados no campo DB_NUMSERI
					24/09/2026 | Ajustes | DAC - Denilso
						Implementado validações conforme alinhamento Evandro/Montilha 
	@return  		lRet )logico)
/*/ 

User function MA265TDOK()
Local _lRet      	:= .T.   												As Logical
Local _lJob   		:=	If( IsBlind(),.T.,.F.)								As Logical
Local _cGrpMot      														As Character

Begin Sequence 
	//Se a chamada for Job não realizar validação
	If _lJob 
		Break  
	Endif 
	//validar somente para Fabrica ou se for Job não validar
	_cGrpMot   	:= AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))		
	If !AllTrim(FWCodFil()) $ _cGrpMot 
		Break
	Endif
	_lRet := MA265TDOK1(_lJob)

End Sequence 
Return _lRet

/*/{Protheus.doc} 	MA265TDOK1
	         		Realiza validação de todos os componentes de acols 
	@author  		DAC - Denilso 
	@since   		15/09/2026
	@return  		Logico
/*/ 
Static Function MA265TDOK1(_lJob)
Local _lRet			:= .T. 													As Logical
Local _cLocaliza   	:= AllTrim(SuperGetMV("CMP_M265TL",,"VEICULO NOVO"))	As Character
Local _cLocal 		:= AllTrim(SuperGetMV("CMP_M265TP",,"VN"))				As Character
Local _cMens		:= ""													As Character
Local _cLocalSDA 	:= If(Type("M->DA_LOCAL")=="C",M->DA_LOCAL,SDA->DA_LOCAL)		As Character
Local _nPosLocal 	:= GDFieldPos('DB_LOCALIZ'	, aHeader)					As Numeric
Local _nPosNumSer   := GDFieldPos('DB_NUMSERI'	, aHeader)					As Numeric
Local _nPosQtde  	:= GDFieldPos('DB_QUANT' 	, aHeader)					As Numeric
Local _nPos				 													As Numeric		

	For _nPos := 1  To Len(aCols)  //Local _nPos				 													As Numeric		
		If !AllTrim(_cLocalSDA) $  _cLocal
			_cMens := "Local "+_cLocalSDA+" não permitido, somente "+_cLocal
			Exit
		ElseIf !AllTrim(aCols[_nPos][_nPosLocal]) $ _cLocaliza
			_cMens := "Endereço "+aCols[_nPos][_nPosLocal]+" não permitido, somente "+_cLocaliza
			Exit
		//Se não esta preenchido numero de serie e ou quantidade diferente de um 
		ElseIf Empty(aCols[_nPos][_nPosNumSer]) 
			_cMens := "Numero de Serie não informado"
			Exit
		ElseIf aCols[_nPos][_nPosQtde] <> 1
			_cMens := "Quantidade "+AllTrim(Str(aCols[_nPos][_nPosQtde]))+" invalida"
			Exit
		Endif
		//Valida se possui Veiculo e chassi
		_cMens := ZLocPrdCha(aCols[_nPos][_nPosNumSer], _cLocal)
		If !Empty(_cMens)
			Exit
		Endif 	
	Next
	If !Empty(_cMens)
		MsgStop(_cMens, "ATENCAO")
		_lRet := .F. 
	Endif
Return _lRet	


/*/{Protheus.doc} 	ZLocPrdCha
	         		Pesquisa inclusão de endereço manual do componentes de acols  tendo por base cabeçalho SDA e chassi informado
	@author  		DAC - Denilso 
	@since   		15/09/2026
	@return  		Logico
/*/ 
Static Function ZLocPrdCha(_cChassi, _cLocal)
Local _cAliasPesq  	:= GetNextAlias()													As Character
// Local _cTipoVeic 	:= AllTrim(SuperGetMV("CMP_M265TP",,"VN"))							As Character
Local _cProduto 	:= If(Type("M->DA_PRODUTO")=="C",M->DA_PRODUTO,SDA->DA_PRODUTO)		As Character
Local _cMens 		:= ""																As Character

Begin Sequence
	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
		SELECT 	NVL( VV1.R_E_C_N_O_, 0)  				AS  NREGVV1
				, NVL( SB1.R_E_C_N_O_, 0)  				AS  NREGSB1
				, NVL( SBF.R_E_C_N_O_, 0)  				AS  NREGSBF
				, NVL( SB1.B1_LOCPAD, '')  				AS  CLOCPAD  
		FROM %Table:VV1% VV1
        LEFT JOIN %Table:SB1% SB1
            ON  SB1.%notDel%
            AND SB1.B1_FILIAL 	= %xFilial:SB1%
            AND SB1.B1_COD   	= %Exp:_cProduto%
        LEFT JOIN %Table:SBF% SBF
            ON  SBF.%notDel%
            AND SBF.BF_FILIAL 	= %xFilial:SBF%
            AND SBF.BF_NUMSERI  = VV1.VV1_CHASSI
        WHERE VV1.%notDel%
            AND VV1.VV1_FILIAL 	= %xFilial:VV1%
            AND VV1.VV1_CHASSI  = %Exp:_cChassi%            
	EndSql
	//            AND (SBF.BF_QUANT - SBF.BF_EMPENHO) > 0 
	//neste caso tem que localizar o veículo
	If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGVV1 == 0
		_cMens := "Nao localizado veículo no cadastro de Veículos, conforme Chassi "+_cChassi
		Break
	Endif 
	If (_cAliasPesq)->NREGSB1 == 0
		_cMens := "Veiculo codigo "+_cProduto+" não localizado no cadastro de veículos"
		Break
	Endif 
	If !AllTrim((_cAliasPesq)->CLOCPAD) $  _cLocal 
		_cMens := "Veiculo "+_cProduto+" com local padrão "+(_cAliasPesq)->CLOCPAD+", diferente do local informado "+_cLocal
		Break
	Endif 
	If (_cAliasPesq)->NREGSBF > 0  
		_cMens := "Veiculo "+_cProduto+" ja possui endereçamento"
		Break
	Endif 
	VV1->(DbGoto((_cAliasPesq)->NREGVV1))
	SB1->(DbGoto((_cAliasPesq)->NREGSB1))
End Sequence
If !Empty(_cAliasPesq) .And. Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return _cMens
