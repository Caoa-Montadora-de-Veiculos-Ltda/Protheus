#INCLUDE "PROTHEUS.CH"
#INCLUDE "RWMAKE.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE "TBICONN.CH"
#INCLUDE "DBSTRUCT.CH"
#INCLUDE "MSGRAPHI.CH"
#INCLUDE "FWMVCDEF.CH"
#INCLUDE 'parmtype.ch'

/*/{Protheus.doc} U_ZFATF003
@param  	
@author 	Antonio Oliveira
@version  	P12.1.23
@since  	20/03/20
@return  	SX1 pergunta "ZFATF005  "
@obs       
@project
@history    carrega dados padrões para o acols do PV
@history    16/12/2026; Joni; Merge dos ajustes de Produção com os do projeto.
/*/

User Function ZFATF003( _nOpc )
Local _aArea   := GetArea()                                       As ARRAY
Local _nLaco   := 0                                               As NUMERIC
Local _cPerg   := "ZFATF005  "                                    As CHARACTER
Local _cLocal  := " "                                             As CHARACTER
Local _cOperac := " "                                             As CHARACTER
Local _cCusto  := " "                                             As CHARACTER   
Local _cTes    := " "                                             As CHARACTER //aCols[1][13]                
Local _lRet    := .T.                                             As LOGICAL   

Default _nOpc  := 0

Begin Sequence 
   //Verifica se libera processo para Anapolis, Carrega valores na TES caso exista acols 
   _lRet := FVldZFT03A(_nOpc, @_cTes)  
   If !_lRet
      Break 
   Endif 

   If !SX1->( DbSeek( _cPerg + '01') )
      Break
       //RecLock("SX1",.T.)
       //SX1->X1_TES   := _cTes   
       //SX1->X1_LOCAL := _cLocal
       //SX1->X1_OPER  := _cOperac
       //SX1->X1_CCUS  := _cCusto
       //MsUnlock()	
   Else
      For _nLaco := 1 to 04    //Numero de perguntas no SX1
         DO CASE
         CASE _nLaco = 1
            RecLock("SX1",.F.)
            SX1->X1_CNT01 := _cTes
            SX1->(MsUnlock())
         CASE _nLaco = 2
            SX1->(DbSeek( _cPerg + '02'))
            RecLock("SX1",.F.)
            SX1->X1_CNT01 := _cLocal
            SX1->(MsUnlock())
         CASE _nLaco = 3
            SX1->(DbSeek( _cPerg + '03'))
            RecLock("SX1",.F.)
            SX1->X1_CNT01 := _cOperac 
            SX1->(MsUnlock())
         CASE _nLaco = 4
            SX1->(DbSeek( _cPerg + '04'))
            RecLock("SX1",.F.)
            SX1->X1_CNT01 := _cCusto 
            SX1->(MsUnlock())
         ENDCASE
      Next
   EndIF
End Sequence 
RestArea(_aArea)
Return _lRet 


//Validar se pode utilizar TES que não Fatura por grupo de Produtos
Static Function FVldZFT03A(_nOpc, _cTes, _cProduto)
Local _nPos       := If(Type("n") == "N",n,1)                              As NUMERIC     
Local _cVeiculo   := AllTrim(SuperGetMv('CAOA_NFR08',.F.,"VEIA"))          As CHARACTER//Grupo de veículos p/ faturamento
Local _cMovto     := ""                                                    As CHARACTER
Local _lRet       := .T.                                                   As LOGICAL   
Local _cGrpMot  := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001")) // GAP474 - ANAPOLIS

Default _cTes     := ""                                                  
Default _cProduto := ""                                             

Begin Sequence 
   //Caso não tenha não valido    
   If Type("aHeader") <> "A" .Or. Type("aCols") <> "A" .Or. _nOpc == 2 
      Break 
   Endif 
   _nCol := aScan(aHeader,{|x|Upper(AllTrim(x[2])) == "C6_PRODUTO"})
   If _nCol > 0
      _cProduto   := aCols[_nPos,_nCol]
   Endif 
   _nCol := aScan(aHeader,{|x|Upper(AllTrim(x[2])) == "C6_TES"})
   If _nCol > 0
      _cTes       := aCols[_nPos,_nCol]
   Endif 

   //Somente para Anapolis   
   If !( AllTrim(FWCodFil()) $ _cGrpMot) // GAP474 - ANAPOLIS
      Break 
   Endif 
   //posso sair em algum momento deverá ser validado e preenchido estes campos
   If Empty( _cProduto ) .Or. Empty( _cTes )
      Break 
   Endif 
      //A partir deste ponto começa a validar 
   _cGrupo := VerProd(_cProduto)
   If Empty(_cGrupo)
		FWAlertWarning("Grupo "+_cGrupo+" do Produto Codigo "+AllTrim(_cProduto)+" não localizado !","ATENCAO")
      _lRet := .F.
      Break 
   Endif
   //Não esta no Grupo 
   If !_cGrupo $ _cVeiculo 
      Break 
   Endif
   _cMovto := VerMov(_cTes)
   If _cGrupo $ _cVeiculo .And. _cMovto == 'N'
      //Validar se pode executar programa na empresa e se esta liberdo para remessa
      //_lRet := U_ZGENUSER( RetCodUsr() ,"ZFATF003" ,.T., .T.)
      lRet := .F.
      If !_lRet 
		   FWAlertWarning("Usuário sem permissão p/ emitir Nota Fiscal de Veiculo sem Movimento Financeiro.!","ZFATF003")
         _lRet := .F.
         Break 
      Endif
   Endif 
End  Sequence 
Return _lRet 



/*/{Protheus.doc} VerProd  
@param      cProduto	
@author    	Antonio Oliveira
@version  	P12.1.24
@since  	   18/07/2025
@return  	_cGrupo
@obs       
@project
@history    Verificar se o Produto É DO GRUPO DE VEÍCULO
/*/
Static Function VerProd(_cProduto)
Local _cQy	   := " "                                                   As CHARACTER
Local _cAlias  := GetNextAlias()                                        As CHARACTER
Local _cGrupo  := ""                                                    As CHARACTER      

Default _cProduto := ""

	_cQy := " SELECT B1_COD,B1_GRUPO " + CRLF 
	_cQy += "  FROM " + RetSQLName("SB1") + CRLF 
	_cQy += " WHERE " + CRLF 
	_cQy += " 	D_E_L_E_T_ = ' ' " + CRLF 
	_cQy += " AND B1_FILIAL = '" + xfilial('SB1') + "' " + CRLF 
	_cQy += " AND B1_COD = '"    + _cProduto + "' " + CRLF  
	_cQy := ChangeQuery(_cQy)
	TcQuery _cQy new Alias (_cAlias)
   IF !(_cAlias)->(EOF())
      _cGrupo := (_cAlias)->B1_GRUPO
   ENDIF
If Select((_cAlias)) <> 0
	(_cAlias)->(DbCloseArea())
	Ferase(_cAlias+GetDBExtension())
Endif 
Return _cGrupo


/*/{Protheus.doc} VerProd  
@param      cProduto	
@author    	Antonio Oliveira
@version  	P12.1.24
@since  	   18/07/2025
@return  	_cGrupo
@obs       
@project
@history    Verificar se o Produto É DO GRUPO DE VEÍCULO
/*/
Static Function VerMov(_cTes)
Local _cQy1	   := " "                                                   As CHARACTER
Local _cAlias  := GetNextAlias()                                        As CHARACTER
Local _cMovto  := "N"                                                   As CHARACTER

Default _cTes  := ""

	_cQy1 := " SELECT F4_CODIGO, F4_DUPLIC " + CRLF 
	_cQy1 += "  FROM " + RetSQLName("SF4")  + CRLF 
	_cQy1 += " WHERE " + CRLF 
	_cQy1 += " 	D_E_L_E_T_ = ' ' " + CRLF 
	_cQy1 += " AND F4_FILIAL = '"    +  xfilial('SF4')  + "' " + CRLF 
	_cQy1 += " AND F4_CODIGO = '"    + _cTes + "' " + CRLF 
	_cQy1 += " AND F4_DUPLIC = 'N'"  + CRLF     
	_cQy1 := ChangeQuery(_cQy1)
	TcQuery _cQy1 new Alias (_cAlias)
	IF (_cAlias)->(EOF())
       _cMovto := 'S'
   ENDIF
If Select((_cAlias)) <> 0
	(_cAlias)->(DbCloseArea())
	Ferase(_cAlias+GetDBExtension())
Endif 
Return _cMovto
