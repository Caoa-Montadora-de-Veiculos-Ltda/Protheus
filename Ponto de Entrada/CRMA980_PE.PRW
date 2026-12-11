#Include "Totvs.CH"
#include "parmtype.ch"

/*/{Protheus.doc} CRMA980
Ponto de Entrada para Cadastro de cliente MVC
@author 	CAOA
@since 
@version 	V.03 
@project	GAP758 - Melhoria Limite de Credito a vista  DAC 17/11/2026
@history    DAC Denilso - 24/02/2023 
            GRUPO CAOA - GAP FIN100 - Campo Matriz Clientes (Revitalizacao Limite de Credito)
            Revictalizacao processo limite de Credito, anteriormente iniciariam o processo com um campo Matriz, apos analise
            nao passou a utilizar este campo utilizando o campo XTPPED para o processo
@history    DAC Denilso - 06/04/2023	        
            GRUPO CAOA GAP FIN108 - Revitalizacao Credito [ Montadora ]
            Unificacao Pecas com Montadora
@Obs   
@tdn        https://tdn.totvs.com/pages/releaseview.action?pageId=616215550
/*/
User Function CRMA980()

Local _aParam   := PARAMIXB
Local _aArea    := GetArea()
Local _lRet     := .T.
Local _oObj     := ""
Local _cIdPonto := ""
Local _cIdModel := ""
Local _nOpcx

Begin Sequence

	If _aParam == NIL

		Return(_lRet)

	EndIf

	_oObj           := _aParam[1]
	_cIdPonto       := _aParam[2]
	_cIdModel       := _aParam[3]
	_nOpcx          := _oObj:GetOperation() // PEGA A OPERACAO

	//Na validacao total do formulario
	//If (_cIdPonto =="FORMPOS")
	//If (_cIdPonto =="MODELPRE")

	If (_cIdPonto =="MODELVLDACTIVE") //Na ativacao do modelo.

		_lRet := ZCRMA980LC(_nOpcx, .F.)  //Processo antes de Atualizar
		Break
		
	ElseIf (_cIdPonto =="MODELCOMMITNTTS") //apos a gravacao total do modelo e fora da transacao.

		If _nOpcx == 3 .or. _nOpcx == 4 //.or. _nOpcx == 5 //Inclusao ou Alteracao ou Excluir

			_lRet := ZCRMA980LC(_nOpcx)
				
			//If nOper == 5
            //	xRet := u_M030DEL()
           	//EndIf
				
			Break

		EndIf

		If _nOpcx == 5 //quando exclusao zero a loja para atualizar todos  DAC 03/04/2023
		
			_cLoja := ""
		
		EndIf

	ElseIf _cIdPonto == "FORMCOMMITTTSPRE" //Antes da gravacao da tabela do formulario.
	
		//Grava log RGLOG
		//Avalia antes de gravar se foi alterado algum campo customizado para gravar tabela de Log SZ2
			
		ZCRMA980VA(/*_cUserSol*/, /*_cRotina*/) //--- ALTERADO
			
		//ElseIf  _cIdPonto == 'MODELPOS'
	
	EndIf

End Sequence

RestArea(_aArea)

Return(_lRet)

/*/{Protheus.doc} ZCRMA980LC
Processa Limite de Credito
@author     CAOA DAC - Denilso
@since      05/05/2023
@version    1.0
@project    FIN108- Revitalizacao L.C
@history    
@Obs   
@tdn        
/*/
Static Function ZCRMA980LC(_nOpcx, _lPrcLog)
Local _lRet   	:= .T.				As Logical 
Local _lZera  	:= .T.				As Logical 
Local _cCodCli						As CharacTer	
Local _cLoja						As CharacTer
Local _cTpCred						As CharacTer
//Local _aRet 						As Array 		//Retorno da funcao ZFATF014
Local _cFilFRocha 	:= AllTrim(SuperGetMV("CMP_FIL301 ",,"2010033001"))		As CharacTer
Local _cFilAnapolis := AllTrim(SuperGetMV("CMP_FIL201 ",,"2010022001"))		As CharacTer

Private nOpcx   := _nOpcx   //necessario pois a funcionalidade ZWSR005 espera como private  DAC 03/04/2023

Default _lPrcLog    := .T.

Begin Sequence
	_cCodCli	    := If(Type("M->A1_COD") 	== "C",M->A1_COD	    ,SA1->A1_COD)
	_cLoja		    := If(Type("M->A1_LOJA") 	== "C",M->A1_LOJA	    ,SA1->A1_LOJA)
	_cTpCred        := If(Type("M->A1_XTPCRED")	== "C",M->A1_XTPCRED	,SA1->A1_XTPCRED)
	If _lPrcLog	//Indica se processa Log's, caso nao somente processar o calculo do L.C. DAC 10/05/2023
       	//If ( ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) .Or. ( AllTrim(FwCodEmp()) == "9010" .And. AllTrim(FwFilial()) == "HAD1" ) ) //Empresa 02-Franco da Rocha | 90- HMB
		If ( AllTrim(FWCodFil()) $ _cFilFRocha ) //ANAPOLIS  GAP474      
			U_ZWSR006( _cCodCli , _cLoja ) // GAP331 - Retirar a integração (ZWSR006) dos pontos de entrada e deixar somente via Job
		EndIf
		//If ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FwFilial()) == "2001" ) .Or. ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" )
		If ( AllTrim(FWCodFil()) $ _cFilFRocha )  .Or. ( AllTrim(FWCodFil()) $ _cFilAnapolis ) //ANAPOLIS e FRANCO DA ROCHA GAP474      
			U_ZF10GENSAP("SA1", _cCodCli+_cLoja, "A1_XCDSAP", _nOpcx)    //LÃª tabela SZ7 para envio SAP
		EndIf
		//U_ZF10GENSAP("SA1", _cCodCli+_cLoja, "A1_XCDSAP", _nOpcx)    //LÃª tabela SZ7 para envio SAP
	Endif
	//GAP758 - Melhoria Limite de Credito a vista  DAC 17/11/2026
	//FwMsgRun(,{ || _aRet := U_ZFATF014(_cCodCli, _cTpCred, _cLoja, .T.) }, 'Limite Credito','Atualizando Limite de Credito Caoa, aguarde...')
	FwMsgRun(,{ || U_ZFATF014(_cCodCli, /*_cTpCred*/, /*_cLoja*/,_lZera , /*_lMens*/) }, 'Limite Credito','Atualizando Limite de Credito Caoa, aguarde...')
	
End Sequence

/* //GAP758 - Melhoria Limite de Credito a vista  DAC 17/11/2026
If ValType(_aRet) <> "A" .or. _aRet == Nil
	_lRet := .F.
EndIF
*/

Return(_lRet)

/*/{Protheus.doc} ZCRMA980LC
Grava LOG para Limite de Credito ZA2
@author     CAOA DAC - Denilso
@since      05/05/2023
@version    1.0
@project    FIN108- Revitalizacao L.C
@history    
@Obs   
@tdn        
/*/
Static Function ZCRMA980VA(_cUserSol, _cRotina)

Local _cAliasPesq  	:= GetNextAlias()
Local _lRet         := .T.
Local _cCampo
Local _cTitulo
Local _xValor
Local _xValorNovo

Default _cUserSol := RetCodUsr()
Default _cRotina  := "CAD. CLIENTES"

Begin Sequence

	BeginSql Alias _cAliasPesq

		SELECT  SX3.X3_CAMPO  AS CAMPO 
			   ,SX3.X3_TITULO AS TITULO 
		FROM %Table:SX3% SX3
		WHERE SX3.%NotDel%
			AND SX3.X3_ARQUIVO = 'SA1'
            AND (SX3.X3_PROPRI IN ('U') OR SUBSTR(SX3.X3_CAMPO,1,4) = 'A1_X')

	EndSql

    /*
			AND SX3.X3_FOLDER = (	SELECT SXA.XA_ORDEM 
								    FROM SXA010 SXA
								    WHERE
										SXA.%NotDel%
									    AND SXA.XA_ALIAS = %Exp:_cTable%
									    AND SXA.XA_PROPRI = 'U' 
                                        AND SXA.XA_DESCRIC LIKE 'Cr%')
    */

	If (_cAliasPesq)->(Eof())

		Break

	Endif

	(_cAliasPesq)->(DbGoTop())

	While (_cAliasPesq)->(!EOF())

		_xValor	:= SA1->(FieldGet(FieldPos((_cAliasPesq)->CAMPO)))

		If _xValor <> Nil

			_cCampo	    := AllTrim( (_cAliasPesq)->CAMPO )
			_xValorNovo := M->(&_cCampo)
			_cTitulo    := Upper(AllTrim( (_cAliasPesq)->TITULO ))

			If  _xValorNovo <> _xValor

				U_ZGENLZA2( _xValor, _xValorNovo, _cCampo, _cTitulo, "CAD. CLIENTES",/*_cUserSol*/)  //ZEMLOG.PRW

			Endif

		EndIf

		(_cAliasPesq)->(DbSkip())

	EndDo

End Sequence

If Select((_cAliasPesq)) <> 0

	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())

Endif

Return _lRet
